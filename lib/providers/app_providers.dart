// V5 Providers — Supabase + Hive + Subscription + Privacy + Analytics
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/errors/app_error.dart';
import '../models/document_model.dart';
import '../models/family_member_model.dart';
import '../models/reminder_model.dart';
import '../models/chat_message_model.dart';
import '../models/action_item_model.dart';
import '../models/opportunity_model.dart';
import '../models/notification_model.dart';
import '../models/subscription_model.dart';
import '../models/privacy_settings_model.dart';
import '../models/processing_job_model.dart';
import '../services/supabase/auth_service.dart';
import '../services/supabase/document_repository.dart';
import '../services/supabase/family_repository.dart';
import '../services/supabase/reminder_repository.dart';
import '../services/ai/gemini_service.dart';
import '../services/intelligence/document_intelligence_service.dart';
import '../services/knowledge_graph_service.dart';
import '../services/opportunity_service.dart';
import '../services/storage_service.dart';
import '../services/subscription_service.dart';
import '../shared/services/hive_cache_service.dart';
import '../data/mock_data.dart';

// ─── Connectivity ─────────────────────────────────────────────────────────────

// Helpers (avoid re-importing dart:convert in method bodies)
dynamic _jsonDecode(String s) => jsonDecode(s);
String  _jsonEncode(dynamic v) => jsonEncode(v);

final connectivityProvider = StreamProvider.autoDispose<bool>((ref) async* {
  final initial = await Connectivity().checkConnectivity();
  yield initial.any((r) => r != ConnectivityResult.none);
  yield* Connectivity().onConnectivityChanged.map(
      (r) => r.any((c) => c != ConnectivityResult.none));
}).select((v) => v.value ?? true);

// ─── Theme / Dark Mode ────────────────────────────────────────────────────────

final darkModeProvider = StateProvider<bool>((ref) {
  return HiveCacheService.instance.getSetting('dark_mode') == 'true';
});

// ─── Core Services ────────────────────────────────────────────────────────────

final storageServiceProvider  = Provider<StorageService>((ref) => StorageService());
final authServiceProvider      = Provider<AuthService>((ref) => AuthService());
final documentRepoProvider     = Provider<DocumentRepository>((ref) => DocumentRepository());
final familyRepoProvider       = Provider<FamilyRepository>((ref) => FamilyRepository());
final reminderRepoProvider     = Provider<ReminderRepository>((ref) => ReminderRepository());
final geminiServiceProvider    = Provider<GeminiService>((ref) => GeminiService());
final docIntelligenceProvider  = Provider<DocumentIntelligenceService>(
    (ref) => DocumentIntelligenceService());
final subscriptionServiceProvider = Provider<SubscriptionService>(
    (ref) => SubscriptionService());

// ─── Auth ─────────────────────────────────────────────────────────────────────

class AuthState {
  final bool   isLoggedIn;
  final String userName;
  final String userContact;
  final String userId;
  const AuthState({
    this.isLoggedIn  = false,
    this.userName    = '',
    this.userContact = '',
    this.userId      = '',
  });
  AuthState copyWith({bool? isLoggedIn, String? userName, String? userContact, String? userId}) =>
      AuthState(
        isLoggedIn:  isLoggedIn  ?? this.isLoggedIn,
        userName:    userName    ?? this.userName,
        userContact: userContact ?? this.userContact,
        userId:      userId      ?? this.userId,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService    _auth;
  final StorageService _storage;
  AuthNotifier(this._auth, this._storage) : super(const AuthState()) { _load(); }

  void _load() {
    final user = _auth.currentUser;
    if (user != null) {
      state = AuthState(
        isLoggedIn:  true,
        userName:    user.userMetadata?['full_name'] as String? ?? user.email?.split('@').first ?? '',
        userContact: user.email ?? '',
        userId:      user.id,
      );
      return;
    }
    final local = _storage.authUser;
    if (local != null) {
      state = AuthState(
        isLoggedIn:  true,
        userName:    local['name']    as String? ?? '',
        userContact: local['contact'] as String? ?? '',
      );
    }
  }

  Future<void> loginWithSupabase({required String email, required String password}) async {
    final r = await _auth.signIn(email: email, password: password);
    final u = r.user;
    if (u != null) {
      final name = u.userMetadata?['full_name'] as String? ?? email.split('@').first;
      await _storage.saveAuthUser(name: name, contact: email);
      state = AuthState(isLoggedIn: true, userName: name, userContact: email, userId: u.id);
    }
  }

  Future<void> signUpWithSupabase({required String email, required String password, required String name}) async {
    final r = await _auth.signUp(email: email, password: password, fullName: name);
    final u = r.user;
    if (u != null) {
      await _storage.saveAuthUser(name: name, contact: email);
      state = AuthState(isLoggedIn: true, userName: name, userContact: email, userId: u.id);
    }
  }

  Future<void> loginLocal({required String name, required String contact}) async {
    await _storage.saveAuthUser(name: name, contact: contact);
    state = AuthState(isLoggedIn: true, userName: name, userContact: contact);
  }

  Future<void> logout() async {
    try { await _auth.signOut(); } catch (_) {}
    await _storage.clearAuth();
    await HiveCacheService.instance.clearAll();
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
    (ref) => AuthNotifier(ref.read(authServiceProvider), ref.read(storageServiceProvider)));

// ─── Family ID ────────────────────────────────────────────────────────────────

final familyIdProvider = StateProvider<String?>((ref) => null);

// ─── Documents ────────────────────────────────────────────────────────────────

class DocumentsNotifier extends StateNotifier<AsyncValue<List<DocumentModel>>> {
  final DocumentRepository _repo;
  final HiveCacheService   _cache;
  DocumentsNotifier(this._repo, this._cache) : super(const AsyncValue.loading()) {
    _loadFromCache();
  }

  void _loadFromCache() {
    final cached = _cache.getDocuments();
    state = AsyncValue.data(cached.isNotEmpty ? cached : List.from(MockData.documents));
  }

  Future<void> syncFromSupabase(String familyId) async {
    try {
      final docs = await _repo.getDocuments(familyId);
      if (docs.isNotEmpty) {
        await _cache.putDocuments(docs);
        state = AsyncValue.data(docs);
      }
    } catch (_) {}
  }

  Future<void> addDocument(DocumentModel doc) async {
    final current = state.value ?? [];
    state = AsyncValue.data([doc, ...current]);
    await _cache.putDocument(doc);
  }

  Future<void> updateDocument(DocumentModel doc) async {
    final current = state.value ?? [];
    state = AsyncValue.data([for (final d in current) if (d.id == doc.id) doc else d]);
    await _cache.putDocument(doc);
  }

  Future<void> deleteDocument(String id) async {
    final current = state.value ?? [];
    state = AsyncValue.data(current.where((d) => d.id != id).toList());
    await _cache.deleteDocument(id);
    try { await _repo.deleteDocument(id); } catch (_) {}
  }
}

final documentsProvider = StateNotifierProvider<DocumentsNotifier, AsyncValue<List<DocumentModel>>>(
    (ref) => DocumentsNotifier(ref.read(documentRepoProvider), HiveCacheService.instance));

final documentsListProvider = Provider<List<DocumentModel>>(
    (ref) => ref.watch(documentsProvider).value ?? []);

final selectedCategoryProvider = StateProvider<DocumentCategory?>((ref) => null);
final searchQueryProvider      = StateProvider<String>((ref) => '');

final filteredDocumentsProvider = Provider<List<DocumentModel>>((ref) {
  var docs = ref.watch(documentsListProvider);
  final cat = ref.watch(selectedCategoryProvider);
  final q   = ref.watch(searchQueryProvider).toLowerCase().trim();
  if (cat != null) docs = docs.where((d) => d.category == cat).toList();
  if (q.isNotEmpty) {
    docs = docs.where((d) =>
        d.title.toLowerCase().contains(q) ||
        d.holderName.toLowerCase().contains(q) ||
        (d.documentNumber?.toLowerCase().contains(q) ?? false)).toList();
  }
  return docs;
});

// ─── Family Members ───────────────────────────────────────────────────────────

class FamilyMembersNotifier extends StateNotifier<List<FamilyMemberModel>> {
  final FamilyRepository _repo;
  final HiveCacheService _cache;
  FamilyMembersNotifier(this._repo, this._cache) : super([]) {
    final cached = _cache.getMembers();
    state = cached.isNotEmpty ? cached : MockData.familyMembers;
  }
  Future<void> syncFromSupabase(String familyId) async {
    try {
      final members = await _repo.getMembers(familyId);
      if (members.isNotEmpty) { await _cache.putMembers(members); state = members; }
    } catch (_) {}
  }
  Future<void> addMember(FamilyMemberModel m) async {
    state = [...state, m]; await _cache.putMember(m);
  }
  Future<void> updateMember(FamilyMemberModel m) async {
    state = [for (final x in state) if (x.id == m.id) m else x];
    await _cache.putMember(m);
  }
  Future<void> deleteMember(String id) async {
    state = state.where((m) => m.id != id).toList();
    await _cache.deleteMember(id);
  }
}

final familyMembersProvider = StateNotifierProvider<FamilyMembersNotifier, List<FamilyMemberModel>>(
    (ref) => FamilyMembersNotifier(ref.read(familyRepoProvider), HiveCacheService.instance));

// ─── Reminders ────────────────────────────────────────────────────────────────

class RemindersNotifier extends StateNotifier<List<ReminderModel>> {
  final HiveCacheService _cache;
  RemindersNotifier(this._cache) : super([]) {
    final cached = _cache.getReminders();
    state = cached.isNotEmpty ? cached : MockData.reminders;
  }
  void addReminder(ReminderModel r) { state = [...state, r]; _cache.putReminder(r); }
  void updateStatus(String id, ReminderStatus status) {
    final idx = state.indexWhere((r) => r.id == id);
    if (idx < 0) return;
    final updated = state[idx].copyWith(status: status);
    state = [...state.sublist(0, idx), updated, ...state.sublist(idx + 1)];
    _cache.putReminder(updated);
  }
  void snooze(String id) {
    final idx = state.indexWhere((r) => r.id == id);
    if (idx < 0) return;
    final snoozed = state[idx].copyWith(
        dueDate: state[idx].dueDate.add(const Duration(days: 3)),
        status: ReminderStatus.upcoming);
    state = [...state.sublist(0, idx), snoozed, ...state.sublist(idx + 1)];
    _cache.putReminder(snoozed);
  }
  void deleteReminder(String id) {
    state = state.where((r) => r.id != id).toList();
    _cache.deleteReminder(id);
  }
}

final remindersProvider = StateNotifierProvider<RemindersNotifier, List<ReminderModel>>(
    (ref) => RemindersNotifier(HiveCacheService.instance));

final upcomingRemindersProvider = Provider<List<ReminderModel>>((ref) => ref
    .watch(remindersProvider)
    .where((r) => r.status == ReminderStatus.upcoming)
    .toList()
  ..sort((a, b) => a.dueDate.compareTo(b.dueDate)));

// ─── Knowledge Graph ──────────────────────────────────────────────────────────

final knowledgeGraphProvider = Provider<KnowledgeGraphService>((ref) {
  final g = KnowledgeGraphService();
  g.update(
    documents: ref.watch(documentsListProvider),
    members:   ref.watch(familyMembersProvider),
    reminders: ref.watch(remindersProvider),
  );
  return g;
});

// ─── Actions ─────────────────────────────────────────────────────────────────

final actionItemsProvider = Provider<List<ActionItem>>(
    (ref) => ref.watch(knowledgeGraphProvider).getUpcomingActions());

final dismissedActionsProvider = StateProvider<Set<String>>((ref) => {});

final activeActionsProvider = Provider<List<ActionItem>>((ref) {
  final actions   = ref.watch(actionItemsProvider);
  final dismissed = ref.watch(dismissedActionsProvider);
  return actions.where((a) => !dismissed.contains(a.id)).toList();
});

// ─── Opportunities ────────────────────────────────────────────────────────────

final opportunitiesProvider = Provider<List<OpportunityModel>>((ref) =>
    OpportunityService.detect(
      documents: ref.watch(documentsListProvider),
      members:   ref.watch(familyMembersProvider),
    ));

final dismissedOpportunitiesProvider = StateProvider<Set<String>>((ref) => {});

final activeOpportunitiesProvider = Provider<List<OpportunityModel>>((ref) {
  final opps      = ref.watch(opportunitiesProvider);
  final dismissed = ref.watch(dismissedOpportunitiesProvider);
  return opps.where((o) => !dismissed.contains(o.id)).toList();
});

// ─── Notifications ────────────────────────────────────────────────────────────

class NotificationsNotifier extends StateNotifier<List<NotificationModel>> {
  NotificationsNotifier() : super(MockData.notifications);
  void markRead(String id) {
    state = [for (final n in state) if (n.id == id) n.copyWith(isRead: true) else n];
  }
  void markAllRead() => state = state.map((n) => n.copyWith(isRead: true)).toList();
  void addNotification(NotificationModel n) => state = [n, ...state];
}

final notificationsProvider = StateNotifierProvider<NotificationsNotifier, List<NotificationModel>>(
    (ref) => NotificationsNotifier());

final unreadNotificationCountProvider = Provider<int>(
    (ref) => ref.watch(notificationsProvider).where((n) => !n.isRead).length);

// ─── Scores ───────────────────────────────────────────────────────────────────

final familyHealthScoreProvider  = Provider<int>((ref) => ref.watch(knowledgeGraphProvider).familyHealthScore());
final completenessScoreProvider  = Provider<int>((ref) => ref.watch(knowledgeGraphProvider).familyCompletenessScore());
final complianceScoreProvider    = Provider<int>((ref) => ref.watch(knowledgeGraphProvider).complianceScore());

// ─── Emergency ───────────────────────────────────────────────────────────────

final emergencyDocumentsProvider = Provider<List<DocumentModel>>((ref) =>
    ref.watch(documentsListProvider)
        .where((d) => d.category == DocumentCategory.identity || d.category == DocumentCategory.insurance)
        .toList());

// ─── Voice ───────────────────────────────────────────────────────────────────

final isListeningProvider     = StateProvider<bool>((ref) => false);
final voiceTranscriptProvider = StateProvider<String>((ref) => '');

// ─── AI Chat ──────────────────────────────────────────────────────────────────

class ChatNotifier extends StateNotifier<List<ChatMessageModel>> {
  final GeminiService _gemini;
  final KnowledgeGraphService Function() _graph;
  ChatNotifier(this._gemini, this._graph) : super([_welcome()]);

  static ChatMessageModel _welcome() => ChatMessageModel(
    id: 'welcome',
    content: '🙏 Namaste! I\'m your Bharat Memory Vault AI.\n\n'
        'I can answer questions about your family\'s documents — expiry dates, '
        'missing documents, summaries, and more.\n\nWhat would you like to know?',
    role: MessageRole.assistant,
    timestamp: DateTime.now(),
  );

  Future<void> sendMessage(String msg) async {
    final userMsg = ChatMessageModel(
        id: 'u_${DateTime.now().millisecondsSinceEpoch}', content: msg,
        role: MessageRole.user, timestamp: DateTime.now());
    final loading = ChatMessageModel(
        id: 'l_${DateTime.now().millisecondsSinceEpoch}', content: '',
        role: MessageRole.assistant, timestamp: DateTime.now(), isLoading: true);
    state = [...state, userMsg, loading];

    String response;
    try {
      final ctx = _graph().buildVaultContextForAI();
      response = await _gemini.assistantResponse(userQuery: msg, vaultContext: ctx);
    } on AiError {
      response = _graph().generateAiResponse(msg);
    } catch (_) {
      response = _graph().generateAiResponse(msg);
    }
    state = [
      ...state.where((m) => !m.isLoading),
      ChatMessageModel(
          id: 'a_${DateTime.now().millisecondsSinceEpoch}', content: response,
          role: MessageRole.assistant, timestamp: DateTime.now()),
    ];
  }

  void clearChat() => state = [_welcome()];
}

final chatProvider = StateNotifierProvider<ChatNotifier, List<ChatMessageModel>>(
    (ref) => ChatNotifier(ref.read(geminiServiceProvider), () => ref.read(knowledgeGraphProvider)));

// ─── V5: Subscription ─────────────────────────────────────────────────────────

final subscriptionProvider = FutureProvider.autoDispose<SubscriptionModel>((ref) async {
  final userId = ref.watch(authProvider).userId;
  if (userId.isEmpty) return SubscriptionModel.free('demo');
  return ref.read(subscriptionServiceProvider).getSubscription(userId);
});

final currentPlanProvider = Provider<SubscriptionPlan>((ref) {
  return ref.watch(subscriptionProvider).valueOrNull?.plan ?? SubscriptionPlan.free;
});

final usageProvider = FutureProvider.autoDispose<UsageModel>((ref) async {
  final userId = ref.watch(authProvider).userId;
  if (userId.isEmpty) return UsageModel.empty('demo');
  return ref.read(subscriptionServiceProvider).getUsage(userId);
});

// ─── V5: Privacy Settings ─────────────────────────────────────────────────────

class PrivacySettingsNotifier extends StateNotifier<PrivacySettings> {
  PrivacySettingsNotifier(String userId)
      : super(_loadFromCache(userId));

  static PrivacySettings _loadFromCache(String userId) {
    final raw = HiveCacheService.instance.getSetting('privacy_$userId');
    if (raw == null) return PrivacySettings.defaults(userId);
    try {
      return PrivacySettings.fromJson(
          _jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return PrivacySettings.defaults(userId);
    }
  }

  void update(PrivacySettings settings) {
    state = settings;
    HiveCacheService.instance
        .setSetting('privacy_${settings.userId}', _jsonEncode(settings.toJson()));
  }

  void toggle({
    bool? allowAiSummaries,
    bool? allowAiAssistant,
    bool? allowOpportunityDetection,
    bool? allowAnalytics,
    bool? sensitiveDocumentBlur,
    int?  autoLockMinutes,
  }) {
    update(state.copyWith(
      allowAiSummaries:          allowAiSummaries,
      allowAiAssistant:          allowAiAssistant,
      allowOpportunityDetection: allowOpportunityDetection,
      allowAnalytics:            allowAnalytics,
      sensitiveDocumentBlur:     sensitiveDocumentBlur,
      autoLockMinutes:           autoLockMinutes,
    ));
  }
}

final privacySettingsProvider =
    StateNotifierProvider<PrivacySettingsNotifier, PrivacySettings>((ref) {
  final userId = ref.watch(authProvider).userId;
  return PrivacySettingsNotifier(userId.isEmpty ? 'demo' : userId);
});

// ─── V5: Processing Jobs ──────────────────────────────────────────────────────

class ProcessingJobsNotifier extends StateNotifier<Map<String, ProcessingJob>> {
  ProcessingJobsNotifier() : super({});

  void startJob(String documentId) {
    final job = ProcessingJob(
      id: 'job_$documentId',
      documentId: documentId,
      status: ProcessingStatus.uploaded,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    state = {...state, documentId: job};
  }

  void updateStatus(String documentId, ProcessingStatus status, {String? error}) {
    final existing = state[documentId];
    if (existing == null) return;
    state = {...state, documentId: existing.copyWith(status: status, errorMessage: error)};
  }

  ProcessingJob? getJob(String documentId) => state[documentId];
}

final processingJobsProvider =
    StateNotifierProvider<ProcessingJobsNotifier, Map<String, ProcessingJob>>(
        (ref) => ProcessingJobsNotifier());

// ─── V5: Language ─────────────────────────────────────────────────────────────

enum AppLanguage { english, hindi, kannada, tamil, telugu }

extension AppLanguageX on AppLanguage {
  String get displayName => switch (this) {
        AppLanguage.english  => 'English',
        AppLanguage.hindi    => 'हिन्दी',
        AppLanguage.kannada  => 'ಕನ್ನಡ',
        AppLanguage.tamil    => 'தமிழ்',
        AppLanguage.telugu   => 'తెలుగు',
      };
  String get code => switch (this) {
        AppLanguage.english  => 'en',
        AppLanguage.hindi    => 'hi',
        AppLanguage.kannada  => 'kn',
        AppLanguage.tamil    => 'ta',
        AppLanguage.telugu   => 'te',
      };
}

final appLanguageProvider = StateProvider<AppLanguage>((ref) {
  final cached = HiveCacheService.instance.getSetting('language');
  return AppLanguage.values.firstWhere(
      (l) => l.code == cached, orElse: () => AppLanguage.english);
});

// ─── V5: Onboarding Preferences ──────────────────────────────────────────────

class OnboardingPrefs {
  final String? managingFor;    // 'myself' | 'parents' | 'children' | 'family'
  final String? primaryProblem; // 'renewals' | 'medical' | 'education' | etc.
  final AppLanguage language;
  final bool remindersEnabled;
  const OnboardingPrefs({
    this.managingFor,
    this.primaryProblem,
    this.language = AppLanguage.english,
    this.remindersEnabled = true,
  });
}

final onboardingPrefsProvider = StateProvider<OnboardingPrefs>((ref) {
  return const OnboardingPrefs();
});

// ─── V5: App Lock ─────────────────────────────────────────────────────────────

final isAppLockedProvider = StateProvider<bool>((ref) => false);

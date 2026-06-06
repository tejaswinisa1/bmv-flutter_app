// Subscription Service — manages plans, usage limits, and paywall logic.
// Uses mock data for now; Razorpay integration is scaffolded with TODOs.
// TODO: Integrate Razorpay when RAZORPAY_KEY_ID env var is set.
// TODO: Optionally integrate RevenueCat for cross-platform subscription management.

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/subscription_model.dart';
import '../core/utils/logger.dart';

class SubscriptionService {
  static const String _subKey   = 'bmv_subscription';
  static const String _usageKey = 'bmv_usage';

  // ── Get current subscription ────────────────────────────────────────────────

  Future<SubscriptionModel> getSubscription(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw   = prefs.getString('${_subKey}_$userId');
    if (raw == null) {
      final free = SubscriptionModel.free(userId);
      await _save(free);
      return free;
    }
    try {
      return SubscriptionModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return SubscriptionModel.free(userId);
    }
  }

  Future<void> _save(SubscriptionModel sub) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${_subKey}_${sub.userId}', jsonEncode(sub.toJson()));
  }

  // ── Simulate upgrade (mock — no real payment) ────────────────────────────────
  // TODO: Replace this with real Razorpay flow:
  //   1. Create order via Edge Function (uses RAZORPAY_KEY_SECRET server-side)
  //   2. Open Razorpay checkout with RAZORPAY_KEY_ID
  //   3. Verify payment signature in Edge Function
  //   4. Update subscription in Supabase subscriptions table
  //   5. Call this method to update local cache

  Future<SubscriptionModel> mockUpgrade({
    required String userId,
    required SubscriptionPlan plan,
    required BillingCycle cycle,
  }) async {
    appLogger.i('Mock upgrade: $userId → ${plan.displayName} (${cycle.name})');
    final now = DateTime.now();
    final expiry = cycle == BillingCycle.yearly
        ? now.add(const Duration(days: 365))
        : now.add(const Duration(days: 30));

    final sub = SubscriptionModel(
      id:            'mock_${DateTime.now().millisecondsSinceEpoch}',
      userId:        userId,
      plan:          plan,
      status:        SubscriptionStatus.active,
      billingCycle:  cycle,
      startDate:     now,
      expiryDate:    expiry,
      isTrialActive: false,
      createdAt:     now,
    );
    await _save(sub);
    return sub;
  }

  Future<SubscriptionModel> cancelSubscription(String userId) async {
    final current = await getSubscription(userId);
    final cancelled = SubscriptionModel(
      id:           current.id,
      userId:       userId,
      plan:         SubscriptionPlan.free,
      status:       SubscriptionStatus.cancelled,
      createdAt:    current.createdAt,
    );
    await _save(cancelled);
    return cancelled;
  }

  // ── Usage tracking ───────────────────────────────────────────────────────────

  Future<UsageModel> getUsage(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw   = prefs.getString('${_usageKey}_$userId');
    if (raw == null) return UsageModel.empty(userId);
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final usage = UsageModel(
        userId:              userId,
        documentsUploaded:   j['documentsUploaded'] as int? ?? 0,
        aiQueriesUsedToday:  j['aiQueriesUsedToday'] as int? ?? 0,
        remindersCount:      j['remindersCount'] as int? ?? 0,
        storageBytesUsed:    j['storageBytesUsed'] as int? ?? 0,
        lastResetDate:       DateTime.parse(j['lastResetDate'] as String),
      );
      // Reset daily AI query count if day changed
      if (!_sameDay(usage.lastResetDate, DateTime.now())) {
        return await _resetDailyUsage(userId, usage);
      }
      return usage;
    } catch (_) {
      return UsageModel.empty(userId);
    }
  }

  Future<UsageModel> incrementUsage(String userId, {
    int docs = 0, int aiQueries = 0, int reminders = 0, int bytes = 0,
  }) async {
    final current = await getUsage(userId);
    final updated = current.increment(
      docs: docs, aiQueries: aiQueries,
      reminders: reminders, storageBytes: bytes,
    );
    await _saveUsage(updated);
    return updated;
  }

  Future<UsageModel> _resetDailyUsage(String userId, UsageModel usage) async {
    final reset = UsageModel(
      userId:            userId,
      documentsUploaded: usage.documentsUploaded,
      aiQueriesUsedToday: 0,
      remindersCount:    usage.remindersCount,
      storageBytesUsed:  usage.storageBytesUsed,
      lastResetDate:     DateTime.now(),
    );
    await _saveUsage(reset);
    return reset;
  }

  Future<void> _saveUsage(UsageModel usage) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${_usageKey}_${usage.userId}', jsonEncode({
      'documentsUploaded':  usage.documentsUploaded,
      'aiQueriesUsedToday': usage.aiQueriesUsedToday,
      'remindersCount':     usage.remindersCount,
      'storageBytesUsed':   usage.storageBytesUsed,
      'lastResetDate':      usage.lastResetDate.toIso8601String(),
    }));
  }

  // ── Paywall checks ───────────────────────────────────────────────────────────

  Future<PaywallResult> checkDocumentUpload(String userId) async {
    final sub   = await getSubscription(userId);
    final usage = await getUsage(userId);
    if (usage.documentsUploaded >= sub.plan.maxDocuments) {
      return PaywallResult.blocked(
        'You\'ve reached the ${sub.plan.maxDocuments} document limit on the ${sub.plan.displayName} plan.',
        SubscriptionPlan.premium,
      );
    }
    return PaywallResult.allowed();
  }

  Future<PaywallResult> checkAiQuery(String userId) async {
    final sub   = await getSubscription(userId);
    final usage = await getUsage(userId);
    if (!sub.plan.hasAiAssistant) {
      return PaywallResult.blocked(
        'AI Assistant is available on Premium and Family Plus plans.',
        SubscriptionPlan.premium,
      );
    }
    if (usage.aiQueriesUsedToday >= sub.plan.maxAiQueriesPerDay) {
      return PaywallResult.blocked(
        'You\'ve used ${sub.plan.maxAiQueriesPerDay} AI queries today. Upgrade for more.',
        SubscriptionPlan.premium,
      );
    }
    return PaywallResult.allowed();
  }

  Future<PaywallResult> checkFeature(String userId, String featureKey) async {
    final sub = await getSubscription(userId);
    final blocked = switch (featureKey) {
      'ai_assistant'         => !sub.plan.hasAiAssistant,
      'action_center'        => !sub.plan.hasActionCenter,
      'opportunity_engine'   => !sub.plan.hasOpportunityEngine,
      'family_sharing'       => !sub.plan.hasFamilySharing,
      'export_reports'       => !sub.plan.hasExportReports,
      'emergency_vault'      => !sub.plan.hasEmergencyVault,
      _                      => false,
    };
    if (blocked) {
      return PaywallResult.blocked(
        'This feature requires an upgrade.',
        SubscriptionPlan.premium,
      );
    }
    return PaywallResult.allowed();
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class PaywallResult {
  final bool isAllowed;
  final String? message;
  final SubscriptionPlan? suggestedPlan;

  const PaywallResult._({
    required this.isAllowed,
    this.message,
    this.suggestedPlan,
  });

  factory PaywallResult.allowed() =>
      const PaywallResult._(isAllowed: true);

  factory PaywallResult.blocked(String message, SubscriptionPlan plan) =>
      PaywallResult._(isAllowed: false, message: message, suggestedPlan: plan);
}

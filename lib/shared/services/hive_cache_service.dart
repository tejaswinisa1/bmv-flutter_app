// Hive offline cache — replaces SharedPreferences JSON blobs for richer querying
// All model data is cached here. SharedPreferences is kept only for flags.
// TODO: Add Hive TypeAdapters via build_runner when adapters are generated.
//       For now, models are stored as JSON maps (type-safe via toJson/fromJson).

import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/logger.dart';
import '../../shared/models/document_model.dart';
import '../../shared/models/family_member_model.dart';
import '../../shared/models/reminder_model.dart';

class HiveCacheService {
  static final HiveCacheService instance = HiveCacheService._();
  HiveCacheService._();

  late Box<String> _documentsBox;
  late Box<String> _membersBox;
  late Box<String> _remindersBox;
  late Box<String> _settingsBox;

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    await Hive.initFlutter();
    _documentsBox     = await Hive.openBox<String>(AppConstants.hiveDocuments);
    _membersBox       = await Hive.openBox<String>(AppConstants.hiveFamilyMembers);
    _remindersBox     = await Hive.openBox<String>(AppConstants.hiveReminders);
    _settingsBox      = await Hive.openBox<String>(AppConstants.hiveSettings);
    _initialized = true;
    appLogger.i('Hive initialized — ${_documentsBox.length} docs cached');
  }

  // ── Documents ──────────────────────────────────────────────────────────────

  List<DocumentModel> getDocuments() {
    return _documentsBox.values
        .map((s) {
          try {
            return DocumentModel.fromJson(jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<DocumentModel>()
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> putDocument(DocumentModel doc) async {
    await _documentsBox.put(doc.id, jsonEncode(doc.toJson()));
  }

  Future<void> putDocuments(List<DocumentModel> docs) async {
    final map = {for (final d in docs) d.id: jsonEncode(d.toJson())};
    await _documentsBox.putAll(map);
  }

  Future<void> deleteDocument(String id) async {
    await _documentsBox.delete(id);
  }

  Future<void> clearDocuments() async {
    await _documentsBox.clear();
  }

  int get documentCount => _documentsBox.length;

  // ── Family Members ─────────────────────────────────────────────────────────

  List<FamilyMemberModel> getMembers() {
    return _membersBox.values
        .map((s) {
          try {
            return FamilyMemberModel.fromJson(
                jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<FamilyMemberModel>()
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<void> putMember(FamilyMemberModel m) async {
    await _membersBox.put(m.id, jsonEncode(m.toJson()));
  }

  Future<void> putMembers(List<FamilyMemberModel> members) async {
    final map = {for (final m in members) m.id: jsonEncode(m.toJson())};
    await _membersBox.putAll(map);
  }

  Future<void> deleteMember(String id) async {
    await _membersBox.delete(id);
  }

  // ── Reminders ──────────────────────────────────────────────────────────────

  List<ReminderModel> getReminders() {
    return _remindersBox.values
        .map((s) {
          try {
            return ReminderModel.fromJson(
                jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<ReminderModel>()
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  Future<void> putReminder(ReminderModel r) async {
    await _remindersBox.put(r.id, jsonEncode(r.toJson()));
  }

  Future<void> putReminders(List<ReminderModel> reminders) async {
    final map = {for (final r in reminders) r.id: jsonEncode(r.toJson())};
    await _remindersBox.putAll(map);
  }

  Future<void> deleteReminder(String id) async {
    await _remindersBox.delete(id);
  }

  // ── Settings / Misc ────────────────────────────────────────────────────────

  String? getSetting(String key) => _settingsBox.get(key);

  Future<void> setSetting(String key, String value) async {
    await _settingsBox.put(key, value);
  }

  Future<void> removeSetting(String key) async {
    await _settingsBox.delete(key);
  }

  // ── Full wipe ──────────────────────────────────────────────────────────────

  Future<void> clearAll() async {
    await _documentsBox.clear();
    await _membersBox.clear();
    await _remindersBox.clear();
    await _settingsBox.clear();
    appLogger.i('Hive cache cleared');
  }

  Future<void> close() async {
    await Hive.close();
    _initialized = false;
  }
}

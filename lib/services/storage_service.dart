// Storage service using SharedPreferences for persistence
// TODO: Migrate to SQLite (sqflite) or Hive for richer query support in production

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/document_model.dart';
import '../models/family_member_model.dart';
import '../models/reminder_model.dart';
import '../data/mock_data.dart';

class StorageService {
  static const String _onboardingKey = 'onboarding_complete';
  static const String _authKey = 'auth_user';
  static const String _familySetupKey = 'family_setup_complete';
  static const String _documentsKey = 'documents';
  static const String _familyMembersKey = 'family_members';

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    // Seed mock data on first launch
    if (!_prefs.containsKey(_documentsKey)) {
      await _seedMockData();
    }
  }

  // ─── Seeding ─────────────────────────────────────────────────────────────────

  Future<void> _seedMockData() async {
    final docsJson =
        MockData.documents.map((d) => jsonEncode(d.toJson())).toList();
    await _prefs.setStringList(_documentsKey, docsJson);

    final membersJson =
        MockData.familyMembers.map((m) => jsonEncode(m.toJson())).toList();
    await _prefs.setStringList(_familyMembersKey, membersJson);
  }

  // ─── Onboarding / Auth ───────────────────────────────────────────────────────

  bool get isOnboardingComplete =>
      _prefs.getBool(_onboardingKey) ?? false;

  Future<void> setOnboardingComplete() async {
    await _prefs.setBool(_onboardingKey, true);
  }

  bool get isFamilySetupComplete =>
      _prefs.getBool(_familySetupKey) ?? false;

  Future<void> setFamilySetupComplete() async {
    await _prefs.setBool(_familySetupKey, true);
  }

  Map<String, dynamic>? get authUser {
    final raw = _prefs.getString(_authKey);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> saveAuthUser(
      {required String name, required String contact}) async {
    await _prefs.setString(
        _authKey, jsonEncode({'name': name, 'contact': contact}));
  }

  Future<void> clearAuth() async {
    await _prefs.remove(_authKey);
    await _prefs.remove(_onboardingKey);
    await _prefs.remove(_familySetupKey);
  }

  // ─── Documents ───────────────────────────────────────────────────────────────

  List<DocumentModel> getDocuments() {
    final list = _prefs.getStringList(_documentsKey) ?? [];
    return list
        .map((s) => DocumentModel.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveDocument(DocumentModel doc) async {
    final docs = getDocuments();
    final idx = docs.indexWhere((d) => d.id == doc.id);
    if (idx >= 0) {
      docs[idx] = doc;
    } else {
      docs.add(doc);
    }
    await _prefs.setStringList(
        _documentsKey, docs.map((d) => jsonEncode(d.toJson())).toList());
  }

  Future<void> deleteDocument(String id) async {
    final docs = getDocuments()..removeWhere((d) => d.id == id);
    await _prefs.setStringList(
        _documentsKey, docs.map((d) => jsonEncode(d.toJson())).toList());
  }

  // ─── Family Members ──────────────────────────────────────────────────────────

  List<FamilyMemberModel> getFamilyMembers() {
    final list = _prefs.getStringList(_familyMembersKey) ?? [];
    if (list.isEmpty) return MockData.familyMembers;
    return list
        .map((s) =>
            FamilyMemberModel.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveFamilyMember(FamilyMemberModel member) async {
    final members = getFamilyMembers();
    final idx = members.indexWhere((m) => m.id == member.id);
    if (idx >= 0) {
      members[idx] = member;
    } else {
      members.add(member);
    }
    await _prefs.setStringList(_familyMembersKey,
        members.map((m) => jsonEncode(m.toJson())).toList());
  }

  Future<void> deleteFamilyMember(String id) async {
    final members = getFamilyMembers()..removeWhere((m) => m.id == id);
    await _prefs.setStringList(_familyMembersKey,
        members.map((m) => jsonEncode(m.toJson())).toList());
  }

  // ─── Reminders ───────────────────────────────────────────────────────────────

  List<ReminderModel> getReminders() {
    // MVP: derive reminders from mock data and document expiry
    return MockData.reminders;
  }
}

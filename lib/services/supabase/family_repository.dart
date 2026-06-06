import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_error.dart';
import '../../core/utils/logger.dart';
import '../../models/family_member_model.dart';
import 'supabase_service.dart';

class FamilyRepository {
  final _client = SupabaseService.client;
  final _uuid = const Uuid();

  // ── Create or get family vault ──────────────────────────────────────────────
  Future<String> getOrCreateFamily(String ownerName) async {
    final uid = SupabaseService.userId;
    try {
      // Check if family already exists
      final existing = await _client
          .from(AppConfig.tableFamilies)
          .select('id')
          .eq('owner_id', uid)
          .maybeSingle();
      if (existing != null) return existing['id'] as String;

      // Create new family
      final familyId = _uuid.v4();
      await _client.from(AppConfig.tableFamilies).insert({
        'id': familyId,
        'owner_id': uid,
        'name': '$ownerName\'s Family Vault',
        'created_at': DateTime.now().toIso8601String(),
      });
      appLogger.i('Family vault created: $familyId');
      return familyId;
    } on PostgrestException catch (e) {
      throw StorageError('Family setup failed: ${e.message}');
    }
  }

  // ── Get family ID for current user ──────────────────────────────────────────
  Future<String?> getFamilyId() async {
    final uid = SupabaseService.userId;
    try {
      final data = await _client
          .from(AppConfig.tableFamilies)
          .select('id')
          .eq('owner_id', uid)
          .maybeSingle();
      return data?['id'] as String?;
    } on PostgrestException catch (e) {
      throw StorageError(e.message);
    }
  }

  // ── Members CRUD ────────────────────────────────────────────────────────────
  Future<List<FamilyMemberModel>> getMembers(String familyId) async {
    try {
      final data = await _client
          .from(AppConfig.tableFamilyMembers)
          .select()
          .eq('family_id', familyId)
          .order('created_at');
      return (data as List).map((r) => _rowToMember(r)).toList();
    } on PostgrestException catch (e) {
      throw StorageError(e.message);
    }
  }

  Future<FamilyMemberModel> addMember({
    required String familyId,
    required String name,
    required FamilyRelation relation,
    int? age,
  }) async {
    final id = _uuid.v4();
    try {
      final response = await _client
          .from(AppConfig.tableFamilyMembers)
          .insert({
            'id': id,
            'family_id': familyId,
            'name': name,
            'relation': relation.name,
            'age': age,
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();
      return _rowToMember(response);
    } on PostgrestException catch (e) {
      throw StorageError(e.message);
    }
  }

  Future<void> updateMember({
    required String id,
    String? name,
    FamilyRelation? relation,
    int? age,
  }) async {
    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (relation != null) updates['relation'] = relation.name;
    if (age != null) updates['age'] = age;
    if (updates.isEmpty) return;
    await _client
        .from(AppConfig.tableFamilyMembers)
        .update(updates)
        .eq('id', id);
  }

  Future<void> deleteMember(String id) async {
    await _client.from(AppConfig.tableFamilyMembers).delete().eq('id', id);
  }

  // ── Row → Model ─────────────────────────────────────────────────────────────
  FamilyMemberModel _rowToMember(Map<String, dynamic> r) {
    return FamilyMemberModel(
      id: r['id'] as String,
      name: r['name'] as String,
      relation: FamilyRelation.values.firstWhere(
        (e) => e.name == r['relation'],
        orElse: () => FamilyRelation.other,
      ),
      age: r['age'] as int?,
      createdAt: DateTime.parse(r['created_at'] as String),
    );
  }
}

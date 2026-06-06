import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_error.dart';
import '../../models/reminder_model.dart';
import 'supabase_service.dart';

class ReminderRepository {
  final _client = SupabaseService.client;
  final _uuid = const Uuid();

  Future<List<ReminderModel>> getReminders(String familyId) async {
    try {
      final data = await _client
          .from(AppConfig.tableReminders)
          .select()
          .eq('family_id', familyId)
          .order('due_date');
      return (data as List).map((r) => _rowToModel(r)).toList();
    } on PostgrestException catch (e) {
      throw StorageError(e.message);
    }
  }

  Future<ReminderModel> createReminder({
    required String familyId,
    required String title,
    required String description,
    required DateTime dueDate,
    required String documentId,
    required String documentTitle,
    required ReminderPriority priority,
  }) async {
    final id = _uuid.v4();
    final row = {
      'id': id,
      'family_id': familyId,
      'title': title,
      'description': description,
      'due_date': dueDate.toIso8601String(),
      'document_id': documentId,
      'document_title': documentTitle,
      'priority': priority.name,
      'status': ReminderStatus.upcoming.name,
      'created_at': DateTime.now().toIso8601String(),
    };
    try {
      final response = await _client
          .from(AppConfig.tableReminders)
          .insert(row)
          .select()
          .single();
      return _rowToModel(response);
    } on PostgrestException catch (e) {
      throw StorageError(e.message);
    }
  }

  Future<void> updateStatus(String id, ReminderStatus status) async {
    await _client
        .from(AppConfig.tableReminders)
        .update({'status': status.name})
        .eq('id', id);
  }

  Future<void> snooze(String id, Duration by) async {
    final reminder = await _client
        .from(AppConfig.tableReminders)
        .select('due_date')
        .eq('id', id)
        .single();
    final current = DateTime.parse(reminder['due_date'] as String);
    await _client
        .from(AppConfig.tableReminders)
        .update({'due_date': current.add(by).toIso8601String()})
        .eq('id', id);
  }

  Future<void> deleteReminder(String id) async {
    await _client.from(AppConfig.tableReminders).delete().eq('id', id);
  }

  ReminderModel _rowToModel(Map<String, dynamic> r) {
    return ReminderModel(
      id: r['id'] as String,
      title: r['title'] as String,
      description: (r['description'] as String?) ?? '',
      dueDate: DateTime.parse(r['due_date'] as String),
      documentId: (r['document_id'] as String?) ?? '',
      documentTitle: (r['document_title'] as String?) ?? '',
      priority: ReminderPriority.values.firstWhere(
        (e) => e.name == r['priority'],
        orElse: () => ReminderPriority.medium,
      ),
      status: ReminderStatus.values.firstWhere(
        (e) => e.name == r['status'],
        orElse: () => ReminderStatus.upcoming,
      ),
      createdAt: DateTime.parse(r['created_at'] as String),
    );
  }
}

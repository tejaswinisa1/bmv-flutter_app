// Audit Service — logs sensitive actions to Supabase audit_logs table.
// Also maintains a local in-memory log for the audit viewer screen.

import 'package:uuid/uuid.dart';
import '../models/audit_log_model.dart';
import '../services/supabase/supabase_service.dart';
import '../core/config/app_config.dart';
import '../core/utils/logger.dart';

class AuditService {
  static final AuditService instance = AuditService._();
  AuditService._();

  final _uuid   = const Uuid();
  final List<AuditLogEntry> _localLog = [];

  List<AuditLogEntry> get localLog => List.unmodifiable(_localLog);

  Future<void> log({
    required AuditAction action,
    String? entityType,
    String? entityId,
    Map<String, dynamic> metadata = const {},
  }) async {
    final userId = SupabaseService.userId;
    if (userId.isEmpty) return;

    final entry = AuditLogEntry(
      id:         _uuid.v4(),
      userId:     userId,
      action:     action,
      entityType: entityType,
      entityId:   entityId,
      metadata:   metadata,
      createdAt:  DateTime.now(),
    );

    // Keep last 50 events in memory for viewer
    _localLog.insert(0, entry);
    if (_localLog.length > 50) _localLog.removeLast();

    appLogger.d('Audit: ${action.displayName} — $entityType/$entityId');

    // Persist to Supabase
    try {
      await SupabaseService.client
          .from(AppConfig.tableAuditLogs)
          .insert({
            'id':          entry.id,
            'user_id':     userId,
            'action':      action.name,
            'entity_type': entityType,
            'entity_id':   entityId,
            'metadata':    metadata,
            'created_at':  entry.createdAt.toIso8601String(),
          });
    } catch (e) {
      appLogger.w('Audit log write failed (non-critical): $e');
    }
  }
}

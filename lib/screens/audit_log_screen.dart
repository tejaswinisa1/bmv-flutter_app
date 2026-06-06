import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/audit_log_model.dart';
import '../services/audit_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';

class AuditLogScreen extends StatelessWidget {
  const AuditLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final logs = AuditService.instance.localLog;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity Log'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('About Activity Log'),
                content: const Text(
                    'This log records all sensitive actions in your vault — '
                    'document uploads, deletions, AI access, and more.\n\n'
                    'Only you can see this log.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
                ],
              ),
            ),
          ),
        ],
      ),
      body: logs.isEmpty
          ? const EmptyState(
              emoji: '📋',
              title: 'No activity yet',
              subtitle: 'Actions you take in the vault will appear here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: logs.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (_, i) => _AuditTile(entry: logs[i]),
            ),
    );
  }
}

class _AuditTile extends StatelessWidget {
  final AuditLogEntry entry;
  const _AuditTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outline.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: const BoxDecoration(
              color: AppColors.primarySurface,
              shape: BoxShape.circle,
            ),
            child: Center(child: Text(entry.action.emoji, style: const TextStyle(fontSize: 16))),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.action.displayName, style: AppTextStyles.titleMedium),
                if (entry.entityType != null)
                  Text(entry.entityType!, style: AppTextStyles.bodySmall),
              ],
            ),
          ),
          Text(
            DateFormat('d MMM, HH:mm').format(entry.createdAt),
            style: AppTextStyles.labelSmall,
          ),
        ],
      ),
    );
  }
}

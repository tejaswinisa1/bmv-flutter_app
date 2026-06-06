import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/document_model.dart';
import '../models/reminder_model.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';

class DocumentDetailScreen extends ConsumerWidget {
  final String documentId;
  final VoidCallback? onAskAI;
  final VoidCallback? onDeleted;

  const DocumentDetailScreen({
    super.key,
    required this.documentId,
    this.onAskAI,
    this.onDeleted,
  });

  Color _categoryColor(DocumentCategory cat) {
    return switch (cat) {
      DocumentCategory.identity => AppColors.categoryIdentity,
      DocumentCategory.finance => AppColors.categoryFinance,
      DocumentCategory.insurance => AppColors.categoryInsurance,
      DocumentCategory.medical => AppColors.categoryMedical,
      DocumentCategory.education => AppColors.categoryEducation,
      DocumentCategory.property => AppColors.categoryProperty,
      DocumentCategory.bills => AppColors.categoryBills,
      DocumentCategory.legal => AppColors.categoryLegal,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.watch(documentsListProvider);
    final doc = docs.firstWhere(
      (d) => d.id == documentId,
      orElse: () => docs.first,
    );
    final reminders = ref.watch(remindersProvider)
        .where((r) => r.documentId == documentId)
        .toList();
    final catColor = _categoryColor(doc.category);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── App bar with gradient ─────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [catColor, catColor.withOpacity(0.7)],
                  ),
                ),
                child: SafeArea(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                        Text(doc.category.emoji,
                            style: const TextStyle(fontSize: 48)),
                        const SizedBox(height: 8),
                        Text(
                          doc.category.displayName,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'delete') {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Delete document?'),
                        content: Text(
                            'This will permanently delete "${doc.title}".'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel')),
                          TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Delete',
                                  style:
                                      TextStyle(color: AppColors.danger))),
                        ],
                      ),
                    );
                    if (ok == true) {
                      await ref
                          .read(documentsProvider.notifier)
                          .deleteDocument(doc.id);
                      if (context.mounted) Navigator.pop(context);
                      onDeleted?.call();
                    }
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                      value: 'delete',
                      child: Row(children: [
                        Icon(Icons.delete_outline, color: AppColors.danger),
                        SizedBox(width: 8),
                        Text('Delete',
                            style: TextStyle(color: AppColors.danger)),
                      ])),
                ],
              ),
            ],
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Title & status ────────────────────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(doc.title,
                            style: AppTextStyles.displayMedium),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      StatusBadge(status: doc.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(doc.holderName,
                      style: AppTextStyles.bodyMedium),
                  const SizedBox(height: AppSpacing.lg),

                  // ── Metadata card ──────────────────────────────────────────
                  _SectionCard(
                    title: 'Document details',
                    children: [
                      if (doc.documentNumber != null)
                        _InfoRow(
                          icon: Icons.tag,
                          label: 'Document No.',
                          value: doc.documentNumber!,
                        ),
                      _InfoRow(
                        icon: Icons.folder_outlined,
                        label: 'Category',
                        value: doc.category.displayName,
                      ),
                      _InfoRow(
                        icon: Icons.person_outline,
                        label: 'Holder',
                        value: doc.holderName,
                      ),
                      if (doc.issueDate != null)
                        _InfoRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'Issue date',
                          value: DateFormat('d MMM yyyy')
                              .format(doc.issueDate!),
                        ),
                      if (doc.expiryDate != null)
                        _InfoRow(
                          icon: Icons.event_outlined,
                          label: 'Expiry date',
                          value: DateFormat('d MMM yyyy')
                              .format(doc.expiryDate!),
                          highlight: doc.status == DocumentStatus.expiringSoon
                              ? AppColors.warning
                              : doc.status == DocumentStatus.expired
                                  ? AppColors.danger
                                  : null,
                        )
                      else
                        const _InfoRow(
                          icon: Icons.all_inclusive,
                          label: 'Expiry',
                          value: 'Does not expire',
                        ),
                      if (doc.notes != null)
                        _InfoRow(
                          icon: Icons.notes,
                          label: 'Notes',
                          value: doc.notes!,
                        ),
                      if (doc.confidenceScore != null)
                        _InfoRow(
                          icon: Icons.verified_outlined,
                          label: 'AI confidence',
                          value:
                              '${(doc.confidenceScore! * 100).round()}%',
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // ── Related reminders ──────────────────────────────────────
                  if (reminders.isNotEmpty) ...[
                    _SectionCard(
                      title: 'Reminders',
                      children: reminders
                          .map((r) => _ReminderRow(reminder: r))
                          .toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // ── Actions ────────────────────────────────────────────────
                  ElevatedButton.icon(
                    onPressed: onAskAI,
                    icon: const Text('🤖',
                        style: TextStyle(fontSize: 16)),
                    label: const Text('Ask AI about this document'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: () => _showReminderDialog(context),
                    icon: const Icon(Icons.notifications_outlined),
                    label: const Text('Set reminder'),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showReminderDialog(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            '🔔 Reminder set! (TODO: integrate local notifications)'),
      ),
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
            child: Text(title, style: AppTextStyles.titleLarge),
          ),
          const Divider(height: 1),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? highlight;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textTertiary),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: 110,
            child: Text(label, style: AppTextStyles.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.bodyMedium.copyWith(
                color: highlight ?? AppColors.textPrimary,
                fontWeight: highlight != null
                    ? FontWeight.w600
                    : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  final ReminderModel reminder;
  const _ReminderRow({required this.reminder});

  @override
  Widget build(BuildContext context) {
    final days = reminder.daysUntilDue;
    final color = switch (reminder.priority) {
      ReminderPriority.high => AppColors.danger,
      ReminderPriority.medium => AppColors.warning,
      ReminderPriority.low => AppColors.info,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
              child: Text(reminder.title, style: AppTextStyles.bodyMedium)),
          Text(
            days < 0
                ? '${-days}d overdue'
                : days == 0
                    ? 'Today'
                    : 'in $days days',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

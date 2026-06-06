import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/timeline_event_model.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';

class TimelineScreen extends ConsumerWidget {
  final void Function(String) onDocumentTap;
  const TimelineScreen({super.key, required this.onDocumentTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events =
        ref.watch(knowledgeGraphProvider).buildTimeline();
    final now = DateTime.now();

    // Group events by year
    final grouped = <int, List<TimelineEvent>>{};
    for (final e in events) {
      final year = e.date.year;
      grouped.putIfAbsent(year, () => []).add(e);
    }
    final sortedYears = grouped.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Timeline'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.md),
            child: Row(
              children: [
                _Legend(color: AppColors.primary, label: 'Past'),
                SizedBox(width: AppSpacing.sm),
                _Legend(color: AppColors.warning, label: 'Upcoming'),
              ],
            ),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: sortedYears.length,
        itemBuilder: (_, yi) {
          final year = sortedYears[yi];
          final yearEvents = grouped[year]!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Year chip
              Container(
                margin: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: year > now.year
                      ? AppColors.warningLight
                      : year == now.year
                          ? AppColors.primarySurface
                          : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: year > now.year
                        ? AppColors.warning
                        : year == now.year
                            ? AppColors.primary
                            : AppColors.divider,
                  ),
                ),
                child: Text(
                  year == now.year ? '$year · Now' : '$year',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: year > now.year
                        ? AppColors.warning
                        : year == now.year
                            ? AppColors.primary
                            : AppColors.textSecondary,
                  ),
                ),
              ),
              // Events for this year
              ...yearEvents.map((e) => _TimelineEventTile(
                    event: e,
                    onTap: e.linkedDocumentId != null
                        ? () => onDocumentTap(e.linkedDocumentId!)
                        : null,
                  )),
            ],
          );
        },
      ),
    );
  }
}

class _TimelineEventTile extends StatelessWidget {
  final TimelineEvent event;
  final VoidCallback? onTap;

  const _TimelineEventTile({required this.event, this.onTap});

  Color get _lineColor {
    if (event.isFuture) return AppColors.warning;
    return switch (event.type) {
      TimelineEventType.documentExpired => AppColors.danger,
      TimelineEventType.opportunityDetected => AppColors.safe,
      _ => AppColors.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left timeline column
            SizedBox(
              width: 48,
              child: Column(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _lineColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: _lineColor.withValues(alpha: 0.4)),
                    ),
                    child: Center(
                      child: Text(event.type.emoji,
                          style: const TextStyle(fontSize: 14)),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 2,
                        color: AppColors.divider,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Content
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(event.title,
                              style: AppTextStyles.titleMedium),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _lineColor.withValues(alpha: 0.1),
                            borderRadius:
                                BorderRadius.circular(AppRadius.full),
                          ),
                          child: Text(
                            event.type.label,
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: _lineColor),
                          ),
                        ),
                      ],
                    ),
                    if (event.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(event.subtitle!, style: AppTextStyles.bodySmall),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined,
                            size: 11, color: AppColors.textTertiary),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat('d MMM yyyy').format(event.date),
                          style: AppTextStyles.labelSmall,
                        ),
                        if (event.isFuture) ...[
                          const SizedBox(width: 8),
                          Text(
                            '(in ${event.date.difference(DateTime.now()).inDays} days)',
                            style: AppTextStyles.labelSmall
                                .copyWith(color: AppColors.warning),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.labelSmall),
      ],
    );
  }
}

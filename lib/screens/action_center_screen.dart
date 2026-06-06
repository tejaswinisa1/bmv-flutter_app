import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/action_item_model.dart';
import '../models/opportunity_model.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';

class ActionCenterScreen extends ConsumerStatefulWidget {
  const ActionCenterScreen({super.key});

  @override
  ConsumerState<ActionCenterScreen> createState() =>
      _ActionCenterScreenState();
}

class _ActionCenterScreenState extends ConsumerState<ActionCenterScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final actions = ref.watch(activeActionsProvider);
    final opportunities = ref.watch(activeOpportunitiesProvider);

    final critical =
        actions.where((a) => a.priority == ActionPriority.critical).toList();
    final upcoming =
        actions.where((a) => a.priority == ActionPriority.upcoming).toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Action Center'),
            Text(
              '${actions.length} actions · ${opportunities.length} opportunities',
              style: AppTextStyles.bodySmall,
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: '🔴 Critical (${critical.length})'),
            Tab(text: '🟡 Upcoming (${upcoming.length})'),
            const Tab(text: '💡 Opportunities'),
          ],
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textTertiary,
          indicatorColor: AppColors.primary,
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          isScrollable: true,
          tabAlignment: TabAlignment.start,
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _ActionList(
            items: critical,
            emptyTitle: 'No critical actions',
            emptySubtitle: 'Your family vault has no urgent issues.',
            emptyEmoji: '✅',
          ),
          _ActionList(
            items: upcoming,
            emptyTitle: 'No upcoming actions',
            emptySubtitle: 'Nothing scheduled. Great job staying on top!',
            emptyEmoji: '🗓️',
          ),
          _OpportunityList(opportunities: opportunities),
        ],
      ),
    );
  }
}

// ─── Action List ─────────────────────────────────────────────────────────────

class _ActionList extends ConsumerWidget {
  final List<ActionItem> items;
  final String emptyTitle, emptySubtitle, emptyEmoji;

  const _ActionList({
    required this.items,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.emptyEmoji,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return EmptyState(
          emoji: emptyEmoji,
          title: emptyTitle,
          subtitle: emptySubtitle);
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, i) => _ActionItemCard(
        item: items[i],
        onDismiss: () => ref.read(dismissedActionsProvider.notifier).state = {
          ...ref.read(dismissedActionsProvider),
          items[i].id,
        },
      ),
    );
  }
}

class _ActionItemCard extends StatelessWidget {
  final ActionItem item;
  final VoidCallback onDismiss;
  const _ActionItemCard({required this.item, required this.onDismiss});

  Color get _color => switch (item.priority) {
        ActionPriority.critical => AppColors.danger,
        ActionPriority.upcoming => AppColors.warning,
        ActionPriority.opportunity => AppColors.safe,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          // Priority stripe
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: _color,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(item.priority.emoji,
                              style: const TextStyle(fontSize: 10)),
                          const SizedBox(width: 4),
                          Text(item.priority.displayName,
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _color)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text(
                        '${item.category.emoji} ${item.category.displayName}',
                        style: AppTextStyles.labelSmall,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: onDismiss,
                      child: const Icon(Icons.close,
                          size: 16, color: AppColors.textTertiary),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(item.title, style: AppTextStyles.titleMedium),
                const SizedBox(height: 4),
                Text(item.description,
                    style: AppTextStyles.bodySmall, maxLines: 2),
                const SizedBox(height: AppSpacing.sm),
                // Impact badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.bolt, size: 12, color: AppColors.secondary),
                      const SizedBox(width: 4),
                      Text(item.impact, style: AppTextStyles.labelSmall),
                    ],
                  ),
                ),
                if (item.dueDate != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(Icons.schedule, size: 12, color: _color),
                      const SizedBox(width: 4),
                      Text(
                        item.daysUntilDue < 0
                            ? 'Overdue by ${-item.daysUntilDue} days'
                            : item.daysUntilDue == 0
                                ? 'Due today'
                                : 'Due ${DateFormat("d MMM").format(item.dueDate!)} (${item.daysUntilDue}d)',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _color),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Action started: ${item.title}')),
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 40),
                    backgroundColor: _color,
                  ),
                  child: const Text('Take Action →'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Opportunity List ─────────────────────────────────────────────────────────

class _OpportunityList extends ConsumerWidget {
  final List<OpportunityModel> opportunities;
  const _OpportunityList({required this.opportunities});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (opportunities.isEmpty) {
      return const EmptyState(
        emoji: '🌟',
        title: 'No opportunities detected',
        subtitle:
            'Add more documents to unlock AI-detected financial and social opportunities.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: opportunities.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, i) => _OpportunityCard(
        opp: opportunities[i],
        onDismiss: () =>
            ref.read(dismissedOpportunitiesProvider.notifier).state = {
          ...ref.read(dismissedOpportunitiesProvider),
          opportunities[i].id,
        },
      ),
    );
  }
}

class _OpportunityCard extends StatelessWidget {
  final OpportunityModel opp;
  final VoidCallback onDismiss;
  const _OpportunityCard({required this.opp, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.safe.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.safe.withValues(alpha: 0.12),
                  AppColors.primary.withValues(alpha: 0.06)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg)),
            ),
            child: Row(
              children: [
                Text(opp.type.emoji,
                    style: const TextStyle(fontSize: 28)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.safeLight,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.full),
                            ),
                            child: const Text(
                              '💡 Potential benefit detected',
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.safe),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(opp.title, style: AppTextStyles.titleMedium),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: onDismiss,
                  child: const Icon(Icons.close,
                      size: 16, color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(opp.description, style: AppTextStyles.bodyMedium),
                const SizedBox(height: AppSpacing.sm),
                // Benefit pill
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.safeLight,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('💰',
                          style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 4),
                      Text(opp.potentialBenefit,
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.safe)),
                    ],
                  ),
                ),
                if (opp.requiredActions.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  const Text('Steps to claim:',
                      style: AppTextStyles.labelMedium),
                  const SizedBox(height: 4),
                  ...opp.requiredActions.map((step) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Row(
                          children: [
                            const Icon(Icons.arrow_right,
                                size: 14, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(step,
                                  style: AppTextStyles.bodySmall),
                            ),
                          ],
                        ),
                      )),
                ],
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  onPressed: () =>
                      ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('Exploring: ${opp.title}')),
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 40),
                    backgroundColor: AppColors.safe,
                  ),
                  child: const Text('Explore Opportunity →'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

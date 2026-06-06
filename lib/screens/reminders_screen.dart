import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/reminder_model.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen>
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
    final all = ref.watch(remindersProvider);
    final upcoming =
        all.where((r) => r.status == ReminderStatus.upcoming).toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final completed =
        all.where((r) => r.status == ReminderStatus.completed).toList();
    final missed =
        all.where((r) => r.status == ReminderStatus.missed).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: 'Upcoming (${upcoming.length})'),
            const Tab(text: 'Completed'),
            const Tab(text: 'Missed'),
          ],
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textTertiary,
          indicatorColor: AppColors.primary,
          labelStyle: const TextStyle(
              fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _ReminderList(items: upcoming, emptyEmoji: '🔔',
              emptyTitle: 'No upcoming reminders',
              emptySubtitle: 'You\'re all caught up! Add documents to track their expiry dates.'),
          _ReminderList(items: completed, emptyEmoji: '✅',
              emptyTitle: 'No completed reminders',
              emptySubtitle: 'Completed reminders will appear here.'),
          _ReminderList(items: missed, emptyEmoji: '⚠️',
              emptyTitle: 'No missed reminders',
              emptySubtitle: 'Great! You haven\'t missed any deadlines.'),
        ],
      ),
    );
  }
}

class _ReminderList extends StatelessWidget {
  final List<ReminderModel> items;
  final String emptyEmoji;
  final String emptyTitle;
  final String emptySubtitle;

  const _ReminderList({
    required this.items,
    required this.emptyEmoji,
    required this.emptyTitle,
    required this.emptySubtitle,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return EmptyState(
          emoji: emptyEmoji, title: emptyTitle, subtitle: emptySubtitle);
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, i) => _ReminderCard(reminder: items[i]),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final ReminderModel reminder;
  const _ReminderCard({required this.reminder});

  Color get _priorityColor => switch (reminder.priority) {
        ReminderPriority.high => AppColors.danger,
        ReminderPriority.medium => AppColors.warning,
        ReminderPriority.low => AppColors.info,
      };

  Color get _priorityBg => switch (reminder.priority) {
        ReminderPriority.high => AppColors.dangerLight,
        ReminderPriority.medium => AppColors.warningLight,
        ReminderPriority.low => AppColors.infoLight,
      };

  String get _dueDateText {
    final days = reminder.daysUntilDue;
    if (days < 0) return '${-days} days overdue';
    if (days == 0) return 'Due today';
    if (days == 1) return 'Due tomorrow';
    return 'Due in $days days';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          // Top accent bar
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: _priorityColor,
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
                    Expanded(
                      child: Text(reminder.title,
                          style: AppTextStyles.titleMedium),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _priorityBg,
                        borderRadius:
                            BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text(
                        reminder.priority.displayName,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _priorityColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(reminder.description,
                    style: AppTextStyles.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Icon(Icons.schedule,
                        size: 13, color: _priorityColor),
                    const SizedBox(width: 4),
                    Text(
                      _dueDateText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _priorityColor,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      DateFormat('d MMM yyyy').format(reminder.dueDate),
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.folder_outlined,
                        size: 12, color: AppColors.textTertiary),
                    const SizedBox(width: 4),
                    Text(reminder.documentTitle,
                        style: AppTextStyles.labelSmall),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/action_item_model.dart';
import '../models/document_model.dart';
import '../models/opportunity_model.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/document_card.dart';
import '../widgets/family_avatar.dart';

class DashboardScreen extends ConsumerWidget {
  final void Function(int) onNavigate;
  final VoidCallback onUpload;
  final void Function(String) onDocumentTap;
  final VoidCallback onNotifications;
  final VoidCallback onEmergency;
  final VoidCallback onInsights;
  final VoidCallback onTimeline;

  const DashboardScreen({
    super.key,
    required this.onNavigate,
    required this.onUpload,
    required this.onDocumentTap,
    required this.onNotifications,
    required this.onEmergency,
    required this.onInsights,
    required this.onTimeline,
  });

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final docs = ref.watch(documentsListProvider);
    final members = ref.watch(familyMembersProvider);
    final healthScore = ref.watch(familyHealthScoreProvider);
    final completeness = ref.watch(completenessScoreProvider);
    final compliance = ref.watch(complianceScoreProvider);
    final actions = ref.watch(activeActionsProvider);
    final opportunities = ref.watch(activeOpportunitiesProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    final expiringSoon =
        docs.where((d) => d.status == DocumentStatus.expiringSoon).toList();
    final expired = docs.where((d) => d.status == DocumentStatus.expired).toList();
    final recentDocs = List.from(docs)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final firstName = auth.userName.split(' ').first;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Header ──────────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: _Header(
                greeting: _greeting(),
                firstName: firstName,
                date: DateFormat('EEEE, d MMMM').format(DateTime.now()),
                unreadCount: unreadCount,
                onNotifications: onNotifications,
                onSettings: () => onNavigate(4),
              ),
            ),

            // ── Family Health Score cards ────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ScoreRow(
                      healthScore: healthScore,
                      completeness: completeness,
                      compliance: compliance,
                    ),
                  ],
                ),
              ),
            ),

            // ── Alert banner ─────────────────────────────────────────────────
            if (expiringSoon.isNotEmpty || expired.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
                  child: _AlertBanner(
                    expiringSoon: expiringSoon,
                    expired: expired,
                    onTap: () => onNavigate(1),
                  ),
                ),
              ),

            // ── Today's Actions ──────────────────────────────────────────────
            if (actions.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md, AppSpacing.lg, AppSpacing.md, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionHeader(
                        title: "Today's Actions",
                        count: actions.length,
                        onSeeAll: () => onNavigate(2),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ...actions.take(2).map((a) => Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: _ActionCard(
                              action: a,
                              onDismiss: () => ref
                                  .read(dismissedActionsProvider.notifier)
                                  .state = {
                                ...ref.read(dismissedActionsProvider),
                                a.id,
                              },
                            ),
                          )),
                    ],
                  ),
                ),
              ),

            // ── Opportunities ────────────────────────────────────────────────
            if (opportunities.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md, AppSpacing.lg, AppSpacing.md, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionHeader(
                        title: 'Detected Opportunities',
                        count: opportunities.length,
                        onSeeAll: () => onNavigate(2),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SizedBox(
                        height: 130,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: opportunities.take(4).length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: AppSpacing.sm),
                          itemBuilder: (_, i) =>
                              _OpportunityChip(opp: opportunities[i]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // ── Quick actions ────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md, AppSpacing.lg, AppSpacing.md, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Quick actions', style: AppTextStyles.titleLarge),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        _QuickAction(emoji: '📤', label: 'Upload', color: AppColors.primary, onTap: onUpload),
                        const SizedBox(width: AppSpacing.sm),
                        _QuickAction(emoji: '🤖', label: 'Ask AI', color: AppColors.secondary, onTap: () => onNavigate(3)),
                        const SizedBox(width: AppSpacing.sm),
                        _QuickAction(emoji: '🚨', label: 'Emergency', color: AppColors.danger, onTap: onEmergency),
                        const SizedBox(width: AppSpacing.sm),
                        _QuickAction(emoji: '📊', label: 'Insights', color: AppColors.categoryProperty, onTap: onInsights),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Family members ────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md, AppSpacing.lg, AppSpacing.md, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Family members', style: AppTextStyles.titleLarge),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      height: 80,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: members.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(width: AppSpacing.md),
                        itemBuilder: (_, i) => FamilyAvatar(
                          member: members[i],
                          size: 52,
                          showLabel: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Expiring Soon section ────────────────────────────────────────
            if (expiringSoon.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md, AppSpacing.lg, AppSpacing.md, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionHeader(
                        title: 'Expiring Soon',
                        count: expiringSoon.length,
                        onSeeAll: () => onNavigate(1),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SizedBox(
                        height: 170,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: expiringSoon.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: AppSpacing.sm),
                          itemBuilder: (_, i) => SizedBox(
                            width: 180,
                            child: DocumentCard(
                              document: expiringSoon[i],
                              onTap: () => onDocumentTap(expiringSoon[i].id),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // ── Recent uploads ────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md, AppSpacing.lg, AppSpacing.md, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Recent uploads', style: AppTextStyles.titleLarge),
                    TextButton(
                        onPressed: () => onNavigate(1),
                        child: const Text('See all')),
                  ],
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
              sliver: SliverGrid.count(
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.sm,
                mainAxisSpacing: AppSpacing.sm,
                childAspectRatio: 0.92,
                children: recentDocs
                    .take(4)
                    .map((d) => DocumentCard(
                          document: d,
                          onTap: () => onDocumentTap(d.id),
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Sub-widgets ───────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final String greeting, firstName, date;
  final int unreadCount;
  final VoidCallback onNotifications, onSettings;

  const _Header({
    required this.greeting,
    required this.firstName,
    required this.date,
    required this.unreadCount,
    required this.onNotifications,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.lg, AppSpacing.md, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$greeting, $firstName 👋',
                    style: AppTextStyles.headlineLarge),
                Text(date, style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
          Stack(
            children: [
              IconButton(
                onPressed: onNotifications,
                icon: const Icon(Icons.notifications_outlined,
                    color: AppColors.textSecondary),
              ),
              if (unreadCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: const BoxDecoration(
                      color: AppColors.danger,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$unreadCount',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            onPressed: onSettings,
            icon: const Icon(Icons.settings_outlined,
                color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  final int healthScore, completeness, compliance;
  const _ScoreRow(
      {required this.healthScore,
      required this.completeness,
      required this.compliance});

  Color _scoreColor(int score) {
    if (score >= 80) return AppColors.safe;
    if (score >= 60) return AppColors.warning;
    return AppColors.danger;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ScoreCard(
            label: 'Family Score',
            value: '$healthScore',
            suffix: '/100',
            color: _scoreColor(healthScore),
            icon: '🏅'),
        const SizedBox(width: AppSpacing.sm),
        _ScoreCard(
            label: 'Completeness',
            value: '$completeness',
            suffix: '%',
            color: _scoreColor(completeness),
            icon: '📋'),
        const SizedBox(width: AppSpacing.sm),
        _ScoreCard(
            label: 'Compliance',
            value: '$compliance',
            suffix: '%',
            color: _scoreColor(compliance),
            icon: '⚖️'),
      ],
    );
  }
}

class _ScoreCard extends StatelessWidget {
  final String label, value, suffix, icon;
  final Color color;
  const _ScoreCard(
      {required this.label,
      required this.value,
      required this.suffix,
      required this.color,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 4),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  TextSpan(
                    text: suffix,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
            Text(label, style: AppTextStyles.labelSmall),
          ],
        ),
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  final List<DocumentModel> expiringSoon, expired;
  final VoidCallback onTap;
  const _AlertBanner(
      {required this.expiringSoon,
      required this.expired,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasExpired = expired.isNotEmpty;
    final color = hasExpired ? AppColors.danger : AppColors.warning;
    final bg = hasExpired ? AppColors.dangerLight : AppColors.warningLight;
    final first = hasExpired ? expired.first : expiringSoon.first;
    final days = first.expiryDate != null
        ? first.expiryDate!.difference(DateTime.now()).inDays
        : 0;
    final msg = hasExpired
        ? '${first.title} has expired!'
        : '${first.title} expires in $days days';
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: color, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
                child: Text(msg,
                    style: AppTextStyles.titleMedium.copyWith(color: color))),
            Icon(Icons.arrow_forward_ios, size: 14, color: color),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int? count;
  final VoidCallback? onSeeAll;
  const _SectionHeader({required this.title, this.count, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: AppTextStyles.titleLarge),
        if (count != null) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            child: Text('$count',
                style: AppTextStyles.labelSmall
                    .copyWith(color: AppColors.primary)),
          ),
        ],
        const Spacer(),
        if (onSeeAll != null)
          TextButton(onPressed: onSeeAll, child: const Text('See all')),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final ActionItem action;
  final VoidCallback onDismiss;
  const _ActionCard({required this.action, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final color = action.priority == ActionPriority.critical
        ? AppColors.danger
        : action.priority == ActionPriority.upcoming
            ? AppColors.warning
            : AppColors.safe;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(action.category.emoji,
                style: const TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text(
                        action.priority.displayName,
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: color),
                      ),
                    ),
                    if (action.dueDate != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        'Due ${action.daysUntilDue < 0 ? "${-action.daysUntilDue}d ago" : "in ${action.daysUntilDue}d"}',
                        style: AppTextStyles.labelSmall,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(action.title, style: AppTextStyles.titleMedium),
                Text(action.impact,
                    style: AppTextStyles.bodySmall
                        .copyWith(color: color)),
              ],
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close, size: 16,
                color: AppColors.textTertiary),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

class _OpportunityChip extends StatelessWidget {
  final OpportunityModel opp;
  const _OpportunityChip({required this.opp});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A6B72), Color(0xFF2E9E5B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(opp.type.emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 6),
          Text(
            opp.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
          Text(
            opp.potentialBenefit,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final String emoji, label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction(
      {required this.emoji,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 4),
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

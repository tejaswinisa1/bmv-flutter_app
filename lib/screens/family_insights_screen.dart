import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/document_model.dart';
import '../models/opportunity_model.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/family_avatar.dart';

class FamilyInsightsScreen extends ConsumerWidget {
  const FamilyInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.watch(documentsListProvider);
    final members = ref.watch(familyMembersProvider);
    final graph = ref.watch(knowledgeGraphProvider);
    final opportunities = ref.watch(activeOpportunitiesProvider);
    final actions = ref.watch(activeActionsProvider);

    final healthScore = ref.watch(familyHealthScoreProvider);
    final completeness = ref.watch(completenessScoreProvider);
    final compliance = ref.watch(complianceScoreProvider);

    final expiringSoon =
        docs.where((d) => d.status == DocumentStatus.expiringSoon).toList();
    final expired =
        docs.where((d) => d.status == DocumentStatus.expired).toList();
    final safe =
        docs.where((d) => d.status == DocumentStatus.safe).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Insights'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.md),
            child: Center(
              child: Text('📊', style: TextStyle(fontSize: 20)),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // ── Score overview ────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Family Health Score',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$healthScore',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 52,
                          fontWeight: FontWeight.w900),
                    ),
                    const Text(
                      '/100',
                      style: TextStyle(
                          color: Colors.white54,
                          fontSize: 20,
                          fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: LinearProgressIndicator(
                    value: healthScore / 100,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    _ScorePill(
                        label: 'Completeness',
                        value: '$completeness%',
                        icon: '📋'),
                    const SizedBox(width: AppSpacing.sm),
                    _ScorePill(
                        label: 'Compliance',
                        value: '$compliance%',
                        icon: '⚖️'),
                    const SizedBox(width: AppSpacing.sm),
                    _ScorePill(
                        label: 'Documents',
                        value: '${docs.length}',
                        icon: '📁'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Document status breakdown ─────────────────────────────────────
          const Text('Document Status', style: AppTextStyles.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              _StatusCard(
                  label: 'Safe',
                  count: safe.length,
                  color: AppColors.safe,
                  icon: '✅'),
              const SizedBox(width: AppSpacing.sm),
              _StatusCard(
                  label: 'Expiring',
                  count: expiringSoon.length,
                  color: AppColors.warning,
                  icon: '⚠️'),
              const SizedBox(width: AppSpacing.sm),
              _StatusCard(
                  label: 'Expired',
                  count: expired.length,
                  color: AppColors.danger,
                  icon: '❌'),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Category distribution ─────────────────────────────────────────
          const Text('By Category', style: AppTextStyles.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          ...DocumentCategory.values.map((cat) {
            final count =
                docs.where((d) => d.category == cat).length;
            if (count == 0) return const SizedBox.shrink();
            return Padding(
              padding:
                  const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _CategoryBar(
                  category: cat,
                  count: count,
                  total: docs.length),
            );
          }),
          const SizedBox(height: AppSpacing.lg),

          // ── Per-member completeness ───────────────────────────────────────
          const Text('Member Completeness', style: AppTextStyles.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          ...members
              .where((m) => m.id != 'fm_home')
              .map((member) {
            final score = graph.completenessScore(member.id);
            final memberDocs =
                docs.where((d) => d.familyMemberId == member.id).length;
            final missing = graph.getMissingDocuments()[member.id] ?? [];
            return Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  FamilyAvatar(member: member, size: 44),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(member.name.split(' ').first,
                                style: AppTextStyles.titleMedium),
                            const Spacer(),
                            Text('$memberDocs docs',
                                style: AppTextStyles.bodySmall),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius:
                              BorderRadius.circular(AppRadius.full),
                          child: LinearProgressIndicator(
                            value: score / 100,
                            backgroundColor: AppColors.divider,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              score >= 80
                                  ? AppColors.safe
                                  : score >= 60
                                      ? AppColors.warning
                                      : AppColors.danger,
                            ),
                            minHeight: 6,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              '$score% complete',
                              style: AppTextStyles.labelSmall,
                            ),
                            if (missing.isNotEmpty) ...[
                              const Spacer(),
                              Text(
                                '${missing.length} missing',
                                style: AppTextStyles.labelSmall
                                    .copyWith(color: AppColors.warning),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: AppSpacing.lg),

          // ── Missing documents ─────────────────────────────────────────────
          _buildMissingDocs(graph),
          const SizedBox(height: AppSpacing.lg),

          // ── Opportunities ─────────────────────────────────────────────────
          Row(
            children: [
              const Text('Opportunities Detected',
                  style: AppTextStyles.titleLarge),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.safeLight,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text('${opportunities.length}',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.safe)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ...opportunities.take(4).map(
                (opp) => Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.safeLight,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(
                        color: AppColors.safe.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Text(opp.type.emoji,
                          style: const TextStyle(fontSize: 24)),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(opp.title,
                                style: AppTextStyles.titleMedium),
                            Text(opp.potentialBenefit,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.safe,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: AppSpacing.lg),

          // ── Risk alerts ───────────────────────────────────────────────────
          const Text('Risk Alerts', style: AppTextStyles.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          if (actions.where((a) => a.priority.index == 0).isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.safeLight,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_outline, color: AppColors.safe),
                  SizedBox(width: 8),
                  Text('No critical risks detected 🎉',
                      style: AppTextStyles.titleMedium),
                ],
              ),
            )
          else
            ...actions
                .where((a) => a.priority.index == 0)
                .map((a) => Container(
                      margin:
                          const EdgeInsets.only(bottom: AppSpacing.sm),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.dangerLight,
                        borderRadius:
                            BorderRadius.circular(AppRadius.lg),
                        border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Text('🔴',
                              style: TextStyle(fontSize: 16)),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(a.title,
                                style: AppTextStyles.titleMedium
                                    .copyWith(color: AppColors.danger)),
                          ),
                        ],
                      ),
                    )),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildMissingDocs(dynamic graph) {
    final missing = graph.getMissingDocuments();
    if (missing.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Missing Documents', style: AppTextStyles.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.warningLight,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border:
                Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: missing.entries
                .map((entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('⚠️',
                              style: TextStyle(fontSize: 14)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: entry.value
                                  .map((doc) => Text(
                                        '• $doc',
                                        style: AppTextStyles.bodySmall,
                                      ))
                                  .toList(),
                            ),
                          ),
                        ],
                      ),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _ScorePill extends StatelessWidget {
  final String label, value, icon;
  const _ScorePill(
      {required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 2),
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800)),
            Text(label,
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final String label, icon;
  final int count;
  final Color color;
  const _StatusCard(
      {required this.label,
      required this.count,
      required this.color,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 4),
            Text('$count',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: color)),
            Text(label, style: AppTextStyles.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final DocumentCategory category;
  final int count, total;
  const _CategoryBar(
      {required this.category, required this.count, required this.total});

  Color get _color => switch (category) {
        DocumentCategory.identity => AppColors.categoryIdentity,
        DocumentCategory.finance => AppColors.categoryFinance,
        DocumentCategory.insurance => AppColors.categoryInsurance,
        DocumentCategory.medical => AppColors.categoryMedical,
        DocumentCategory.education => AppColors.categoryEducation,
        DocumentCategory.property => AppColors.categoryProperty,
        DocumentCategory.bills => AppColors.categoryBills,
        DocumentCategory.legal => AppColors.categoryLegal,
      };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(category.emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 80,
          child: Text(category.displayName,
              style: AppTextStyles.bodySmall),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: LinearProgressIndicator(
              value: count / total.clamp(1, total),
              backgroundColor: AppColors.divider,
              valueColor: AlwaysStoppedAnimation<Color>(_color),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 24,
          child: Text('$count',
              style: AppTextStyles.labelMedium,
              textAlign: TextAlign.right),
        ),
      ],
    );
  }
}

// Admin Dashboard — accessible only to admin users
// TODO: Add admin_users table check before rendering this screen
// TODO: Connect to real Supabase aggregates when backend is set up

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  // TODO: Replace with real admin check from Supabase admin_users table
  bool _isAdmin(String userId) {
    // Placeholder: hardcode admin user IDs or check a role claim in JWT
    return userId.isNotEmpty; // Allow any logged-in user for demo
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    if (!_isAdmin(auth.userId)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin')),
        body: const EmptyState(
          emoji: '🔒',
          title: 'Access Denied',
          subtitle: 'You do not have admin privileges.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: AppSpacing.md),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.dangerLight,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            child: const Text('ADMIN', style: TextStyle(color: AppColors.danger, fontSize: 11, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // ── Metrics grid ──────────────────────────────────────────────
          const Text('Platform Metrics', style: AppTextStyles.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: AppSpacing.sm,
            mainAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: const [
              _MetricCard(emoji: '👥', label: 'Total Users', value: '—', note: 'Connect to profiles table'),
              _MetricCard(emoji: '🏛️', label: 'Families', value: '—', note: 'Connect to families table'),
              _MetricCard(emoji: '📄', label: 'Documents', value: '—', note: 'Connect to documents table'),
              _MetricCard(emoji: '⭐', label: 'Active Subs', value: '—', note: 'Connect to subscriptions table'),
              _MetricCard(emoji: '🤖', label: 'AI Queries Today', value: '—', note: 'Connect to usage_metrics'),
              _MetricCard(emoji: '❌', label: 'Failed OCR Jobs', value: '—', note: 'Connect to processing_jobs'),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // ── TODO tasks ────────────────────────────────────────────────
          const Text('Setup Checklist', style: AppTextStyles.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          ...[
            ('Connect Supabase aggregates to metrics', false),
            ('Create admin_users table with role check', false),
            ('Build support tickets screen', false),
            ('Add system events log view', false),
            ('Wire usage_metrics table', false),
            ('Add Razorpay subscription webhook handler', false),
          ].map((item) => Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.xs),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Icon(
                  item.$2 ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 18,
                  color: item.$2 ? AppColors.safe : AppColors.textTertiary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(item.$1, style: AppTextStyles.bodyMedium)),
              ],
            ),
          )),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String emoji, label, value, note;
  const _MetricCard({required this.emoji, required this.label, required this.value, required this.note});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          Text(value, style: AppTextStyles.displayMedium.copyWith(color: AppColors.primary)),
          Text(label, style: AppTextStyles.bodySmall),
        ],
      ),
    );
  }
}

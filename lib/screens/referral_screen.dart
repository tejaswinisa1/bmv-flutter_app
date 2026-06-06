import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../models/referral_model.dart';
import '../providers/app_providers.dart';
import '../services/analytics_service.dart';
import '../theme/app_theme.dart';

class ReferralScreen extends ConsumerWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final code = ReferralModel.generateCode(
        auth.userId.isNotEmpty ? auth.userId : 'DEMO01');

    return Scaffold(
      appBar: AppBar(title: const Text('Invite & Earn')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // ── Hero ──────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Column(
              children: [
                const Text('🎁', style: TextStyle(fontSize: 48)),
                const SizedBox(height: AppSpacing.md),
                const Text(
                  'Invite friends & family',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'They get 1 month Premium free.\nYou get rewards when they upgrade.',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                // Referral code
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        code,
                        style: const TextStyle(
                          color: Colors.white, fontSize: 22,
                          fontWeight: FontWeight.w900, letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: code));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('✅ Referral code copied!')),
                          );
                          AnalyticsService.instance.track(AnalyticsEvent.referralCodeCopied);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: const Icon(Icons.copy, color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Share options ─────────────────────────────────────────────
          ElevatedButton.icon(
            onPressed: () async {
              final msg = 'Join Bharat Memory Vault — India\'s AI document manager for families! '
                  'Use my code $code for 1 month Premium FREE.\n'
                  'Download: https://bharatmemoryvault.in/download?ref=$code';
              await Share.share(msg);
              AnalyticsService.instance.track(AnalyticsEvent.referralCodeCopied,
                  properties: {'method': 'share'});
            },
            icon: const Icon(Icons.share),
            label: const Text('Share via WhatsApp / SMS'),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(
                  text: 'Use my Bharat Memory Vault referral code: $code'));
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Share link copied!')));
            },
            icon: const Icon(Icons.link),
            label: const Text('Copy referral link'),
          ),
          const SizedBox(height: AppSpacing.xl),

          // ── How it works ──────────────────────────────────────────────
          const Text('How it works', style: AppTextStyles.titleLarge),
          const SizedBox(height: AppSpacing.md),
          ...[
            ('1️⃣', 'Share your code', 'Send it to family and friends'),
            ('2️⃣', 'They sign up', 'They get 1 month Premium free'),
            ('3️⃣', 'You earn', 'Get rewards when they upgrade to paid'),
          ].map((step) => Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Text(step.$1, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(step.$2, style: AppTextStyles.titleMedium),
                      Text(step.$3, style: AppTextStyles.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          )),
          const SizedBox(height: AppSpacing.xl),

          // ── Stats placeholder ─────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Stat('0', 'Referrals'),
                _Stat('₹0', 'Earned'),
                _Stat('0', 'Active'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value, label;
  const _Stat(this.value, this.label);
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(value, style: AppTextStyles.displayMedium.copyWith(color: AppColors.primary)),
      Text(label, style: AppTextStyles.bodySmall),
    ],
  );
}

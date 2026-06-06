import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/subscription_model.dart';
import '../services/analytics_service.dart';
import '../theme/app_theme.dart';
import 'pricing_screen.dart';

/// Inline paywall shown when user hits a plan limit.
class PaywallScreen extends ConsumerWidget {
  final String featureName;
  final String reason;
  final SubscriptionPlan suggestedPlan;
  final VoidCallback? onDismiss;

  const PaywallScreen({
    super.key,
    required this.featureName,
    required this.reason,
    this.suggestedPlan = SubscriptionPlan.premium,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AnalyticsService.instance.track(AnalyticsEvent.paywallSeen,
          properties: {'feature': featureName, 'reason': reason});
    });

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88, height: 88,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 20),
                  ],
                ),
                child: const Center(child: Text('⭐', style: TextStyle(fontSize: 40))),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Upgrade to ${suggestedPlan.displayName}',
                style: AppTextStyles.displayMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                reason,
                style: AppTextStyles.bodyLarge.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              // Feature highlights
              ...suggestedPlan.features.take(4).map((f) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, size: 18, color: AppColors.safe),
                    const SizedBox(width: AppSpacing.sm),
                    Text(f, style: AppTextStyles.bodyMedium),
                  ],
                ),
              )),
              const SizedBox(height: AppSpacing.xl),
              ElevatedButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => PricingScreen(
                      onUpgraded: () => Navigator.pop(context),
                    ))),
                child: Text('See Plans — from ₹${suggestedPlan.monthlyPriceInr}/month →'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () {
                  onDismiss?.call();
                  Navigator.pop(context);
                },
                child: const Text('Maybe later'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Helper: show paywall as a modal sheet
Future<void> showPaywall(
  BuildContext context, {
  required String featureName,
  required String reason,
  SubscriptionPlan suggestedPlan = SubscriptionPlan.premium,
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: PaywallScreen(
          featureName: featureName,
          reason: reason,
          suggestedPlan: suggestedPlan,
        ),
      ),
    ),
  );
}

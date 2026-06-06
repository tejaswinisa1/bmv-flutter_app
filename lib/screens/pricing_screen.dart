import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/subscription_model.dart';
import '../providers/app_providers.dart';
import '../services/analytics_service.dart';
import '../theme/app_theme.dart';

class PricingScreen extends ConsumerStatefulWidget {
  final VoidCallback? onUpgraded;
  const PricingScreen({super.key, this.onUpgraded});

  @override
  ConsumerState<PricingScreen> createState() => _PricingScreenState();
}

class _PricingScreenState extends ConsumerState<PricingScreen> {
  BillingCycle _cycle  = BillingCycle.yearly;
  bool         _loading = false;

  Future<void> _upgrade(SubscriptionPlan plan) async {
    if (plan == SubscriptionPlan.free) return;
    setState(() => _loading = true);

    // TODO: Integrate Razorpay here.
    // Steps:
    //  1. Call Supabase Edge Function 'create_razorpay_order' with plan + cycle
    //  2. Edge function uses RAZORPAY_KEY_SECRET to create order, returns order_id
    //  3. Open Razorpay checkout: Razorpay.open({key: RAZORPAY_KEY_ID, order_id: ...})
    //  4. On success callback, call Edge Function 'verify_payment' with payment_id + signature
    //  5. Edge function verifies and updates subscriptions table
    //  6. Call subscriptionService.mockUpgrade() to update local state

    await Future.delayed(const Duration(seconds: 1)); // simulate network
    final svc    = ref.read(subscriptionServiceProvider);
    final userId = ref.read(authProvider).userId;
    if (userId.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    await svc.mockUpgrade(userId: userId, plan: plan, cycle: _cycle);

    AnalyticsService.instance.track(AnalyticsEvent.subscriptionStarted, properties: {
      'plan': plan.name, 'cycle': _cycle.name,
    });

    setState(() => _loading = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('✅ Upgraded to ${plan.displayName}! Welcome aboard.'),
        backgroundColor: AppColors.safe,
      ));
      widget.onUpgraded?.call();
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPlan = ref.watch(currentPlanProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose Your Plan'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: const Column(
                children: [
                  Text('🏛️', style: TextStyle(fontSize: 40)),
                  SizedBox(height: AppSpacing.sm),
                  Text(
                    'Bharat Memory Vault',
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Your Family\'s AI Chief of Staff',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // ── Billing toggle ───────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CycleTab(
                    label: 'Monthly',
                    selected: _cycle == BillingCycle.monthly,
                    onTap: () => setState(() => _cycle = BillingCycle.monthly),
                  ),
                  _CycleTab(
                    label: 'Yearly  💰 Save 25%',
                    selected: _cycle == BillingCycle.yearly,
                    onTap: () => setState(() => _cycle = BillingCycle.yearly),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // ── Plan cards ───────────────────────────────────────────────
            _PlanCard(
              plan: SubscriptionPlan.free,
              cycle: _cycle,
              isCurrent: currentPlan == SubscriptionPlan.free,
              onSelect: () => _upgrade(SubscriptionPlan.free),
              loading: _loading,
            ),
            const SizedBox(height: AppSpacing.md),
            _PlanCard(
              plan: SubscriptionPlan.premium,
              cycle: _cycle,
              isCurrent: currentPlan == SubscriptionPlan.premium,
              highlighted: true,
              onSelect: () => _upgrade(SubscriptionPlan.premium),
              loading: _loading,
            ),
            const SizedBox(height: AppSpacing.md),
            _PlanCard(
              plan: SubscriptionPlan.familyPlus,
              cycle: _cycle,
              isCurrent: currentPlan == SubscriptionPlan.familyPlus,
              onSelect: () => _upgrade(SubscriptionPlan.familyPlus),
              loading: _loading,
            ),
            const SizedBox(height: AppSpacing.xl),

            // ── Trust badges ────────────────────────────────────────────
            const _TrustBadges(),
            const SizedBox(height: AppSpacing.lg),

            // ── Payment note ────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_outline, size: 16, color: AppColors.primary),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Payments powered by Razorpay. 100% secure. Cancel anytime.',
                      style: TextStyle(fontSize: 12, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _CycleTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _CycleTab({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.full),
          boxShadow: selected
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 6)]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final BillingCycle cycle;
  final bool isCurrent;
  final bool highlighted;
  final VoidCallback onSelect;
  final bool loading;

  const _PlanCard({
    required this.plan,
    required this.cycle,
    required this.isCurrent,
    required this.onSelect,
    required this.loading,
    this.highlighted = false,
  });

  int get price =>
      cycle == BillingCycle.yearly ? plan.yearlyPriceInr : plan.monthlyPriceInr;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: highlighted ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: highlighted
            ? null
            : Border.all(color: AppColors.divider),
        boxShadow: highlighted
            ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 20, offset: const Offset(0, 6))]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(plan.emoji, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  plan.displayName,
                  style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800,
                    color: highlighted ? Colors.white : AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                if (highlighted)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: const Text('POPULAR', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price == 0 ? 'Free' : '₹$price',
                  style: TextStyle(
                    fontSize: 32, fontWeight: FontWeight.w900,
                    color: highlighted ? Colors.white : AppColors.textPrimary,
                  ),
                ),
                if (price > 0)
                  Text(
                    cycle == BillingCycle.yearly ? '/year' : '/month',
                    style: TextStyle(
                      fontSize: 13,
                      color: highlighted ? Colors.white70 : AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
            if (price > 0 && cycle == BillingCycle.yearly)
              Text(
                '≈ ₹${(price / 12).round()}/month',
                style: TextStyle(fontSize: 12, color: highlighted ? Colors.white60 : AppColors.textTertiary),
              ),
            const SizedBox(height: AppSpacing.md),
            ...plan.features.map((f) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline, size: 14,
                      color: highlighted ? Colors.white70 : AppColors.safe),
                  const SizedBox(width: 8),
                  Expanded(child: Text(f, style: TextStyle(
                    fontSize: 13,
                    color: highlighted ? Colors.white : AppColors.textPrimary,
                  ))),
                ],
              ),
            )),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: isCurrent
                  ? Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: highlighted ? Colors.white.withValues(alpha: 0.2) : AppColors.primarySurface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: Text(
                        '✓ Current plan',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14,
                          color: highlighted ? Colors.white : AppColors.primary,
                        ),
                      ),
                    )
                  : plan == SubscriptionPlan.free
                      ? null
                      : ElevatedButton(
                          onPressed: loading ? null : onSelect,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: highlighted ? Colors.white : AppColors.primary,
                            foregroundColor: highlighted ? AppColors.primary : Colors.white,
                            minimumSize: const Size(double.infinity, 48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
                          ),
                          child: loading
                              ? SizedBox(
                                  width: 20, height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(highlighted ? AppColors.primary : Colors.white),
                                  ),
                                )
                              : Text('Upgrade to ${plan.displayName} →'),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustBadges extends StatelessWidget {
  const _TrustBadges();

  @override
  Widget build(BuildContext context) {
    const badges = [
      ('🔒', 'Secure\nPayments'),
      ('🏦', 'Razorpay\nPowered'),
      ('❌', 'Cancel\nAnytime'),
      ('🇮🇳', 'Made for\nIndia'),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: badges.map((b) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(b.$1, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 4),
          Text(b.$2, textAlign: TextAlign.center,
              style: AppTextStyles.labelSmall),
        ],
      )).toList(),
    );
  }
}

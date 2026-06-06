import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/family_member_model.dart';
import '../models/subscription_model.dart';
import '../providers/app_providers.dart';
import '../shared/services/hive_cache_service.dart';
import '../theme/app_theme.dart';
import '../widgets/family_avatar.dart';
import 'pricing_screen.dart';
import 'referral_screen.dart';
import 'privacy_center_screen.dart';
import 'audit_log_screen.dart';
import 'admin_dashboard_screen.dart';

class SettingsScreen extends ConsumerWidget {
  final VoidCallback onLogout;
  final VoidCallback onTimeline;
  final VoidCallback onInsights;
  final VoidCallback onEmergency;

  const SettingsScreen({
    super.key,
    required this.onLogout,
    required this.onTimeline,
    required this.onInsights,
    required this.onEmergency,
  });

  void _push(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth     = ref.watch(authProvider);
    final members  = ref.watch(familyMembersProvider);
    final docs     = ref.watch(documentsListProvider);
    final isDark   = ref.watch(darkModeProvider);
    final language = ref.watch(appLanguageProvider);
    final plan     = ref.watch(currentPlanProvider);
    final cs       = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // ── Profile ────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Row(
              children: [
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      auth.userName.isNotEmpty ? auth.userName[0].toUpperCase() : '?',
                      style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(auth.userName, style: AppTextStyles.titleLarge.copyWith(color: Colors.white)),
                    Text(auth.userContact, style: AppTextStyles.bodySmall.copyWith(color: Colors.white70)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text('${plan.emoji} ${plan.displayName}',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ],
                )),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Stats ──────────────────────────────────────────────────────
          Row(children: [
            _StatTile(value: '${docs.length}', label: 'Documents'),
            const SizedBox(width: AppSpacing.sm),
            _StatTile(value: '${members.length}', label: 'Members'),
          ]),
          const SizedBox(height: AppSpacing.lg),

          // ── Subscription ───────────────────────────────────────────────
          const _SectionHeader('Subscription'),
          _SettingsTile(
            icon: Icons.star_outline_rounded,
            title: plan == SubscriptionPlan.free ? 'Upgrade to Premium' : 'Manage Subscription',
            subtitle: plan == SubscriptionPlan.free
                ? 'Unlock AI, Action Center & more'
                : '${plan.displayName} — Active',
            titleColor: AppColors.secondary,
            onTap: () => _push(context, const PricingScreen()),
          ),
          _SettingsTile(
            icon: Icons.card_giftcard_outlined,
            title: 'Invite & Earn',
            subtitle: 'Refer friends, get rewards',
            onTap: () => _push(context, const ReferralScreen()),
          ),
          const SizedBox(height: AppSpacing.md),

          // ── Family ─────────────────────────────────────────────────────
          const _SectionHeader('Family'),
          ...members.map((m) => _SettingsTile(
            leading: FamilyAvatar(member: m, size: 36),
            title: m.name,
            subtitle: m.relation.displayName + (m.age != null ? ' · ${m.age} yrs' : ''),
          )),
          _SettingsTile(
            icon: Icons.person_add_outlined,
            title: 'Add family member',
            titleColor: AppColors.primary,
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Go to Family Setup to add members'))),
          ),
          const SizedBox(height: AppSpacing.md),

          // ── Explore ────────────────────────────────────────────────────
          const _SectionHeader('Explore'),
          _SettingsTile(icon: Icons.timeline_outlined,  title: 'Family Timeline',  subtitle: 'Document history & upcoming events', onTap: onTimeline),
          _SettingsTile(icon: Icons.insights_outlined,  title: 'Family Insights',  subtitle: 'Scores, analytics & opportunities',  onTap: onInsights),
          _SettingsTile(icon: Icons.emergency_outlined, title: 'Emergency Vault',  subtitle: 'Quick access in emergencies',         onTap: onEmergency),
          const SizedBox(height: AppSpacing.md),

          // ── Appearance ─────────────────────────────────────────────────
          const _SectionHeader('Appearance'),
          _SwitchTile(
            icon: Icons.dark_mode_outlined,
            title: 'Dark Mode',
            subtitle: isDark ? 'On' : 'Off',
            value: isDark,
            onToggle: (v) {
              ref.read(darkModeProvider.notifier).state = v;
              HiveCacheService.instance.setSetting('dark_mode', v.toString());
            },
          ),
          _SettingsTile(
            icon: Icons.language_outlined,
            title: 'Language',
            subtitle: language.displayName,
            onTap: () => _showLanguagePicker(context, ref),
          ),
          const SizedBox(height: AppSpacing.md),

          // ── Notifications ──────────────────────────────────────────────
          const _SectionHeader('Notifications'),
          _SettingsTile(icon: Icons.notifications_outlined, title: 'Renewal Alerts',  subtitle: 'Get notified before documents expire', onTap: () => _comingSoon(context)),
          _SettingsTile(icon: Icons.schedule_outlined,      title: 'Reminder Times',  subtitle: 'Configure reminder lead times',        onTap: () => _comingSoon(context)),
          const SizedBox(height: AppSpacing.md),

          // ── Security & Privacy ─────────────────────────────────────────
          const _SectionHeader('Security & Privacy'),
          _SettingsTile(icon: Icons.lock_outlined,   title: 'App Lock',     subtitle: 'PIN or biometric protection',                          onTap: () => _comingSoon(context)),
          _SettingsTile(icon: Icons.privacy_tip_outlined, title: 'Privacy Center', subtitle: 'Control AI access, data, and privacy settings', onTap: () => _push(context, const PrivacyCenterScreen())),
          _SettingsTile(icon: Icons.history_outlined, title: 'Activity Log', subtitle: 'See what actions were taken in your vault',            onTap: () => _push(context, const AuditLogScreen())),
          _SettingsTile(icon: Icons.download_outlined, title: 'Export Data', subtitle: 'Download encrypted backup',                           onTap: () => _comingSoon(context)),
          const SizedBox(height: AppSpacing.md),

          // ── Legal ──────────────────────────────────────────────────────
          const _SectionHeader('Legal'),
          _SettingsTile(icon: Icons.policy_outlined,      title: 'Privacy Policy',  onTap: () => _showPrivacyPolicy(context)),
          _SettingsTile(icon: Icons.description_outlined, title: 'Terms of Service', onTap: () => _showTerms(context)),
          const SizedBox(height: AppSpacing.md),

          // ── Account ────────────────────────────────────────────────────
          const _SectionHeader('Account'),
          _SettingsTile(icon: Icons.admin_panel_settings_outlined, title: 'Admin Dashboard', subtitle: 'Admin only', onTap: () => _push(context, const AdminDashboardScreen())),
          _SettingsTile(icon: Icons.logout_rounded,       title: 'Sign out',    titleColor: AppColors.textSecondary,  onTap: () => _confirmSignOut(context, ref)),
          _SettingsTile(icon: Icons.delete_forever_outlined, title: 'Delete vault', titleColor: AppColors.danger, subtitle: 'Permanently delete all data', onTap: () => _confirmDelete(context, ref)),
          const SizedBox(height: AppSpacing.xl),

          Text(
            'Bharat Memory Vault V5 · Privacy-first · Made in 🇮🇳',
            style: AppTextStyles.bodySmall.copyWith(color: cs.onSurface.withValues(alpha: 0.35)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  void _comingSoon(BuildContext ctx) => ScaffoldMessenger.of(ctx)
      .showSnackBar(const SnackBar(content: Text('Coming soon!')));

  void _showLanguagePicker(BuildContext ctx, WidgetRef ref) {
    final current = ref.read(appLanguageProvider);
    showModalBottomSheet(
      context: ctx,
      backgroundColor: Theme.of(ctx).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: AppSpacing.md),
          const Text('Select Language', style: AppTextStyles.headlineMedium),
          ...AppLanguage.values.map((lang) => ListTile(
            title: Text(lang.displayName),
            leading: Icon(
              current == lang ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: current == lang ? AppColors.primary : AppColors.textTertiary,
            ),
            onTap: () {
              ref.read(appLanguageProvider.notifier).state = lang;
              HiveCacheService.instance.setSetting('language', lang.code);
              Navigator.pop(ctx);
            },
          )),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext ctx, WidgetRef ref) async {
    final ok = await showDialog<bool>(context: ctx, builder: (_) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text('Your vault data stays on this device.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, true),  child: const Text('Sign out')),
      ],
    ));
    if (ok == true) { await ref.read(authProvider.notifier).logout(); onLogout(); }
  }

  Future<void> _confirmDelete(BuildContext ctx, WidgetRef ref) async {
    final ok = await showDialog<bool>(context: ctx, builder: (_) => AlertDialog(
      title: const Text('Delete vault forever?'),
      content: const Text('This permanently deletes ALL documents, family members, and your account. Cannot be undone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete forever', style: TextStyle(color: AppColors.danger))),
      ],
    ));
    if (ok == true) {
      try { await ref.read(authServiceProvider).deleteAccount(); } catch (_) {}
      await ref.read(authProvider.notifier).logout();
      onLogout();
    }
  }

  void _showPrivacyPolicy(BuildContext ctx) => showDialog(context: ctx, builder: (_) => AlertDialog(
    title: const Text('Privacy Policy'),
    content: const SingleChildScrollView(child: Text(
      'Bharat Memory Vault Privacy Policy\nLast updated: June 2026\n\n'
      '1. DATA STORAGE: Documents stored in private Supabase bucket with RLS.\n\n'
      '2. AI ACCESS: Text is processed for summaries. Raw files are never shared.\n\n'
      '3. DELETION: Delete your vault anytime from Settings → Delete vault.\n\n'
      'Contact: privacy@bharatmemoryvault.in',
    )),
    actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
  ));

  void _showTerms(BuildContext ctx) => showDialog(context: ctx, builder: (_) => AlertDialog(
    title: const Text('Terms of Service'),
    content: const SingleChildScrollView(child: Text(
      '• Use the app for lawful personal document storage only\n'
      '• Not for documents that don\'t belong to you or your family\n'
      '• AI-extracted data may not be 100% accurate — verify important documents\n'
      '• Service provided "as is" without warranty',
    )),
    actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
  ));
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 0, AppSpacing.sm),
    child: Text(title.toUpperCase(), style: AppTextStyles.labelSmall.copyWith(
      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
      letterSpacing: 0.8,
    )),
  );
}

class _SettingsTile extends StatelessWidget {
  final Widget? leading;
  final IconData? icon;
  final String title;
  final String? subtitle;
  final Color? titleColor;
  final VoidCallback? onTap;
  const _SettingsTile({this.leading, this.icon, required this.title, this.subtitle, this.titleColor, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
      ),
      child: ListTile(
        leading: leading ?? (icon != null
            ? Icon(icon, size: 20, color: titleColor ?? cs.onSurface.withValues(alpha: 0.6))
            : null),
        title: Text(title, style: AppTextStyles.titleMedium.copyWith(color: titleColor ?? cs.onSurface)),
        subtitle: subtitle != null
            ? Text(subtitle!, style: AppTextStyles.bodySmall.copyWith(color: cs.onSurface.withValues(alpha: 0.5)))
            : null,
        trailing: onTap != null ? Icon(Icons.chevron_right, size: 18, color: cs.onSurface.withValues(alpha: 0.3)) : null,
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onToggle;
  const _SwitchTile({required this.icon, required this.title, required this.subtitle, required this.value, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
      ),
      child: ListTile(
        leading: Icon(icon, size: 20, color: cs.onSurface.withValues(alpha: 0.6)),
        title: Text(title, style: AppTextStyles.titleMedium.copyWith(color: cs.onSurface)),
        subtitle: Text(subtitle, style: AppTextStyles.bodySmall.copyWith(color: cs.onSurface.withValues(alpha: 0.5))),
        trailing: Switch(
          value: value, onChanged: onToggle,
          activeThumbColor: AppColors.primary,
          activeTrackColor: AppColors.primary.withValues(alpha: 0.35),
        ),
        onTap: () => onToggle(!value),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value, label;
  const _StatTile({required this.value, required this.label});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
        ),
        child: Column(children: [
          Text(value, style: AppTextStyles.displayMedium.copyWith(color: AppColors.primary)),
          Text(label, style: AppTextStyles.bodySmall.copyWith(color: cs.onSurface.withValues(alpha: 0.5))),
        ]),
      ),
    );
  }
}

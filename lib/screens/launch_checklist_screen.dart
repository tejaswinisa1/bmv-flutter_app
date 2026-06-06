// App Store Launch Checklist — developer reference screen
// Not shown to end users; accessible via admin only.

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../theme/app_theme.dart';

class LaunchChecklistScreen extends StatefulWidget {
  const LaunchChecklistScreen({super.key});

  @override
  State<LaunchChecklistScreen> createState() => _LaunchChecklistScreenState();
}

class _LaunchChecklistScreenState extends State<LaunchChecklistScreen> {
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _appVersion = info.version);
    });
  }

  static const _checklist = [
    _CheckItem('Privacy policy added to app and website',              false),
    _CheckItem('Terms of service added to app and website',            false),
    _CheckItem('App icon created (1024x1024 PNG)',                     false),
    _CheckItem('Splash screen configured',                             true),
    _CheckItem('Camera & storage permissions declared in manifest',    true),
    _CheckItem('Supabase Storage bucket set to private',               false),
    _CheckItem('RLS policies enabled on all tables',                   false),
    _CheckItem('GEMINI_API_KEY moved to Edge Functions only',          false),
    _CheckItem('RAZORPAY_KEY_ID and KEY_SECRET set in env',            false),
    _CheckItem('Production Supabase URL set in .env',                  false),
    _CheckItem('flutter_local_notifications tested on device',         false),
    _CheckItem('OCR tested with camera and gallery on physical device',false),
    _CheckItem('Dark mode tested on both iOS and Android',             false),
    _CheckItem('Offline mode tested (airplane mode)',                  false),
    _CheckItem('Analytics events verified firing',                     false),
    _CheckItem('Crash reporting configured (Sentry / Firebase)',       false),
    _CheckItem('Test account created in production Supabase',          false),
    _CheckItem('App reviewed for WCAG accessibility basics',           false),
    _CheckItem('Google Play store listing created',                    false),
    _CheckItem('Apple TestFlight build uploaded',                      false),
  ];

  @override
  Widget build(BuildContext context) {
    final done  = _checklist.where((c) => c.done).length;
    final total = _checklist.length;
    final pct   = (done / total * 100).round();

    return Scaffold(
      appBar: AppBar(title: const Text('Launch Checklist')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Progress
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark]),
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Column(children: [
              Text('$pct%', style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900)),
              const Text('Launch Ready', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.full),
                child: LinearProgressIndicator(
                  value: done / total,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 8),
              Text('$done / $total items complete', style: const TextStyle(color: Colors.white70, fontSize: 13)),
              if (_appVersion.isNotEmpty)
                Text('v$_appVersion', style: const TextStyle(color: Colors.white54, fontSize: 11)),
            ]),
          ),
          const SizedBox(height: AppSpacing.lg),

          ...['Setup', 'Security', 'Features', 'Payments', 'Testing', 'Publishing'].map((cat) {
            final items = _checklist.where((c) => c.category(cat)).toList();
            if (items.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 0, AppSpacing.sm),
                  child: Text(cat.toUpperCase(),
                      style: AppTextStyles.labelSmall.copyWith(
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
                          letterSpacing: 0.8)),
                ),
                ...items.map((item) => Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: item.done
                        ? AppColors.safeLight
                        : Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: item.done
                          ? AppColors.safe.withValues(alpha: 0.3)
                          : Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
                    ),
                  ),
                  child: ListTile(
                    leading: Icon(
                      item.done ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 20,
                      color: item.done ? AppColors.safe : AppColors.textTertiary,
                    ),
                    title: Text(item.label,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: item.done ? AppColors.safe : null,
                          decoration: item.done ? TextDecoration.lineThrough : null,
                        )),
                    dense: true,
                  ),
                )),
                const SizedBox(height: AppSpacing.sm),
              ],
            );
          }),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _CheckItem {
  final String label;
  final bool done;
  const _CheckItem(this.label, this.done);

  bool category(String cat) {
    return switch (cat) {
      'Setup'      => label.contains('policy') || label.contains('icon') || label.contains('Splash') || label.contains('permission') || label.contains('Supabase'),
      'Security'   => label.contains('RLS') || label.contains('GEMINI') || label.contains('private') || label.contains('RAZORPAY'),
      'Features'   => label.contains('OCR') || label.contains('notifications') || label.contains('Dark') || label.contains('Offline'),
      'Payments'   => label.contains('RAZORPAY') || label.contains('production Supabase'),
      'Testing'    => label.contains('tested') || label.contains('Test account') || label.contains('Analytics') || label.contains('Crash') || label.contains('WCAG'),
      'Publishing' => label.contains('Play') || label.contains('TestFlight') || label.contains('listing'),
      _            => false,
    };
  }
}

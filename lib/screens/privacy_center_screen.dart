import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/privacy_settings_model.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';

class PrivacyCenterScreen extends ConsumerWidget {
  const PrivacyCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final privacy = ref.watch(privacySettingsProvider);
    final notifier = ref.read(privacySettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Center')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // ── Header ────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary.withValues(alpha: 0.08), AppColors.primarySurface],
              ),
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: const Row(
              children: [
                Text('🔒', style: TextStyle(fontSize: 36)),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your Privacy, Your Control', style: AppTextStyles.titleLarge),
                      SizedBox(height: 4),
                      Text(
                        'We never sell your data. Documents stay on your device and your secure vault.',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── What we store ─────────────────────────────────────────────
          const _InfoSection(
            emoji: '🗄️',
            title: 'What data we store',
            points: [
              'Document files in your private Supabase storage bucket',
              'Extracted text for AI search and reminders',
              'Metadata: document type, dates, holder name',
              'Family member names and relations',
              'Reminders and action items you create',
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          const _InfoSection(
            emoji: '🤖',
            title: 'What AI can access',
            points: [
              'Extracted text from documents (not the raw files)',
              'Document metadata for answering your questions',
              'Family member context for personalised answers',
              'Nothing is sent to AI without your consent settings below',
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          const _InfoSection(
            emoji: '🛡️',
            title: 'How documents are protected',
            points: [
              'Stored in a private Supabase bucket — no public access',
              'Row-level security: only your account can read your data',
              'HTTPS encryption in transit',
              'AES-256 encryption at rest (Supabase default)',
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── AI Controls ───────────────────────────────────────────────
          const _SectionTitle('AI Privacy Controls'),
          const SizedBox(height: AppSpacing.sm),
          _PrivacyToggle(
            icon: Icons.summarize_outlined,
            title: 'Allow AI summaries',
            subtitle: 'Let AI generate summaries for uploaded documents',
            value: privacy.allowAiSummaries,
            onToggle: (v) => notifier.toggle(allowAiSummaries: v),
          ),
          _PrivacyToggle(
            icon: Icons.smart_toy_outlined,
            title: 'Allow AI assistant',
            subtitle: 'Let AI answer questions about your vault',
            value: privacy.allowAiAssistant,
            onToggle: (v) => notifier.toggle(allowAiAssistant: v),
          ),
          _PrivacyToggle(
            icon: Icons.lightbulb_outline,
            title: 'Allow opportunity detection',
            subtitle: 'Let AI detect scholarships and government schemes',
            value: privacy.allowOpportunityDetection,
            onToggle: (v) => notifier.toggle(allowOpportunityDetection: v),
          ),
          _PrivacyToggle(
            icon: Icons.analytics_outlined,
            title: 'Allow analytics',
            subtitle: 'Help improve the app with anonymous usage data',
            value: privacy.allowAnalytics,
            onToggle: (v) => notifier.toggle(allowAnalytics: v),
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Security Controls ─────────────────────────────────────────
          const _SectionTitle('Security'),
          const SizedBox(height: AppSpacing.sm),
          _PrivacyToggle(
            icon: Icons.blur_on,
            title: 'Sensitive document blur',
            subtitle: 'Blur document previews when app is in background',
            value: privacy.sensitiveDocumentBlur,
            onToggle: (v) => notifier.toggle(sensitiveDocumentBlur: v),
          ),
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.xs),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2)),
            ),
            child: ListTile(
              leading: const Icon(Icons.lock_clock_outlined),
              title: const Text('Auto-lock timeout'),
              subtitle: Text(privacy.autoLockMinutes == 0
                  ? 'Disabled'
                  : '${privacy.autoLockMinutes} minutes'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showAutoLockPicker(context, ref, privacy),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Data Actions ──────────────────────────────────────────────
          const _SectionTitle('Your Data Rights'),
          const SizedBox(height: AppSpacing.sm),
          _ActionTile(
            icon: Icons.download_outlined,
            title: 'Export my vault',
            subtitle: 'Download all your data as an encrypted backup',
            color: AppColors.primary,
            onTap: () => _showExportDialog(context),
          ),
          _ActionTile(
            icon: Icons.delete_outline,
            title: 'Delete my data',
            subtitle: 'Permanently remove all documents and account data',
            color: AppColors.danger,
            onTap: () => _showDeleteDialog(context),
          ),
          const SizedBox(height: AppSpacing.xl),
          const Center(
            child: Text(
              'Questions? privacy@bharatmemoryvault.in',
              style: AppTextStyles.bodySmall,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  void _showAutoLockPicker(BuildContext ctx, WidgetRef ref, PrivacySettings p) {
    showModalBottomSheet(
      context: ctx,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: AppSpacing.md),
          const Text('Auto-lock after', style: AppTextStyles.headlineMedium),
          const SizedBox(height: AppSpacing.sm),
          ...[0, 1, 2, 5, 10, 15].map((min) => ListTile(
            title: Text(min == 0 ? 'Disabled' : '$min minutes'),
            leading: Icon(
              p.autoLockMinutes == min ? Icons.radio_button_checked : Icons.radio_button_off,
              color: p.autoLockMinutes == min ? AppColors.primary : AppColors.textTertiary,
            ),
            onTap: () {
              ref.read(privacySettingsProvider.notifier).toggle(autoLockMinutes: min);
              Navigator.pop(ctx);
            },
          )),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  void _showExportDialog(BuildContext ctx) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Export vault data'),
        content: const Text(
            'This will generate a password-protected ZIP of all your documents and metadata.\n\n'
            'Feature coming soon. You will receive an email when the export is ready.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext ctx) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Delete all data?', style: TextStyle(color: AppColors.danger)),
        content: const Text(
            'This permanently deletes ALL your documents, family data, and account. '
            'This cannot be undone.\n\nTo proceed, go to Settings → Delete vault.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ],
      ),
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 0, AppSpacing.sm),
    child: Text(title.toUpperCase(),
        style: AppTextStyles.labelSmall.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            letterSpacing: 0.8)),
  );
}

class _InfoSection extends StatelessWidget {
  final String emoji, title;
  final List<String> points;
  const _InfoSection({required this.emoji, required this.title, required this.points});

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
        children: [
          Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text(title, style: AppTextStyles.titleMedium),
          ]),
          const SizedBox(height: AppSpacing.sm),
          ...points.map((p) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('• ', style: TextStyle(color: AppColors.primary)),
                Expanded(child: Text(p, style: AppTextStyles.bodySmall)),
              ],
            ),
          )),
        ],
      ),
    );
  }
}

class _PrivacyToggle extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onToggle;
  const _PrivacyToggle({
    required this.icon, required this.title, required this.subtitle,
    required this.value, required this.onToggle,
  });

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
        trailing: Switch(value: value, onChanged: onToggle, activeThumbColor: AppColors.primary),
        onTap: () => onToggle(!value),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final Color color;
  final VoidCallback onTap;
  const _ActionTile({required this.icon, required this.title, required this.subtitle,
    required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: ListTile(
        leading: Icon(icon, size: 20, color: color),
        title: Text(title, style: AppTextStyles.titleMedium.copyWith(color: color)),
        subtitle: Text(subtitle, style: AppTextStyles.bodySmall),
        trailing: Icon(Icons.chevron_right, size: 18, color: color),
        onTap: onTap,
      ),
    );
  }
}

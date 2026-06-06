import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/document_model.dart';
import '../models/family_member_model.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';

class EmergencyVaultScreen extends ConsumerStatefulWidget {
  final void Function(String) onDocumentTap;
  const EmergencyVaultScreen({super.key, required this.onDocumentTap});

  @override
  ConsumerState<EmergencyVaultScreen> createState() =>
      _EmergencyVaultScreenState();
}

class _EmergencyVaultScreenState extends ConsumerState<EmergencyVaultScreen>
    with SingleTickerProviderStateMixin {
  bool _emergencyMode = false;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.08)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _activateEmergencyMode() {
    HapticFeedback.heavyImpact();
    setState(() => _emergencyMode = true);
  }

  @override
  Widget build(BuildContext context) {
    final allDocs = ref.watch(documentsListProvider);
    final members = ref.watch(familyMembersProvider);

    // Emergency quick access documents
    final identityDocs =
        allDocs.where((d) => d.category == DocumentCategory.identity).toList();
    final insuranceDocs =
        allDocs.where((d) => d.category == DocumentCategory.insurance).toList();
    final medicalDocs =
        allDocs.where((d) => d.category == DocumentCategory.medical).toList();

    // Find blood group info from medical documents (used in future iteration)
    // ignore: unused_local_variable
    final bloodGroupNote = medicalDocs
        .where((d) => d.notes?.toLowerCase().contains('blood') == true)
        .map((d) => d.notes)
        .firstOrNull;

    return Scaffold(
      backgroundColor:
          _emergencyMode ? const Color(0xFF1A0505) : AppColors.background,
      appBar: AppBar(
        backgroundColor:
            _emergencyMode ? const Color(0xFF2D0808) : AppColors.surface,
        foregroundColor: _emergencyMode ? Colors.white : AppColors.textPrimary,
        title: Row(
          children: [
            if (_emergencyMode)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: 8),
                decoration: const BoxDecoration(
                    color: AppColors.danger, shape: BoxShape.circle),
              ),
            Text(
              _emergencyMode ? '🚨 EMERGENCY MODE' : 'Emergency Vault',
              style: TextStyle(
                color: _emergencyMode ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: [
          if (_emergencyMode)
            TextButton(
              onPressed: () => setState(() => _emergencyMode = false),
              child: const Text('Exit', style: TextStyle(color: Colors.white70)),
            ),
        ],
      ),
      body: Column(
        children: [
          // Emergency activation button
          if (!_emergencyMode)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(AppSpacing.md),
              child: ScaleTransition(
                scale: _pulseAnim,
                child: ElevatedButton.icon(
                  onPressed: _activateEmergencyMode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 64),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg)),
                    elevation: 4,
                    shadowColor: AppColors.danger.withValues(alpha: 0.5),
                  ),
                  icon: const Icon(Icons.emergency, size: 24),
                  label: const Text(
                    'Activate Emergency Mode',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),

          if (_emergencyMode)
            Container(
              margin: const EdgeInsets.all(AppSpacing.md),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.5)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.emergency, color: AppColors.danger),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Emergency mode active. Critical documents are shown below.',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                // ── Emergency Contacts ────────────────────────────────────
                _EmergencySection(
                  title: 'Emergency Contacts',
                  icon: '📞',
                  emergencyMode: _emergencyMode,
                  child: const Column(
                    children: [
                      _ContactTile(
                          name: 'Ambulance', number: '108', icon: '🚑'),
                      _ContactTile(
                          name: 'Police', number: '100', icon: '🚔'),
                      _ContactTile(
                          name: 'Fire', number: '101', icon: '🚒'),
                      _ContactTile(
                          name: 'Family Doctor',
                          number: '+91 98765 43210',
                          icon: '👨‍⚕️'),
                      // TODO: Load from user's contacts
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // ── Blood Group ───────────────────────────────────────────
                _EmergencySection(
                  title: 'Medical Info',
                  icon: '🩸',
                  emergencyMode: _emergencyMode,
                  child: Column(
                    children: members
                        .where((m) => m.id != 'fm_home')
                        .map((m) => Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 6, horizontal: 4),
                              child: Row(
                                children: [
                                  Text(m.initials,
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(m.name,
                                            style: AppTextStyles.titleMedium),
                                        Text(
                                          'Age ${m.age ?? "?"} · ${m.relation.displayName}',
                                          style: AppTextStyles.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.dangerLight,
                                      borderRadius: BorderRadius.circular(
                                          AppRadius.full),
                                    ),
                                    child: const Text('🩸 Check records',
                                        style: TextStyle(
                                            fontSize: 10,
                                            color: AppColors.danger)),
                                  ),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // ── Identity Documents ────────────────────────────────────
                _EmergencySection(
                  title: 'Identity Documents',
                  icon: '🪪',
                  emergencyMode: _emergencyMode,
                  child: identityDocs.isEmpty
                      ? const Text('No identity documents')
                      : Column(
                          children: identityDocs
                              .map((d) => _QuickDocTile(
                                    doc: d,
                                    onTap: () =>
                                        widget.onDocumentTap(d.id),
                                  ))
                              .toList(),
                        ),
                ),
                const SizedBox(height: AppSpacing.md),

                // ── Insurance ─────────────────────────────────────────────
                _EmergencySection(
                  title: 'Insurance Policies',
                  icon: '🛡️',
                  emergencyMode: _emergencyMode,
                  child: insuranceDocs.isEmpty
                      ? const Text('No insurance documents')
                      : Column(
                          children: insuranceDocs
                              .map((d) => _QuickDocTile(
                                    doc: d,
                                    onTap: () =>
                                        widget.onDocumentTap(d.id),
                                  ))
                              .toList(),
                        ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _EmergencySection extends StatelessWidget {
  final String title, icon;
  final Widget child;
  final bool emergencyMode;

  const _EmergencySection({
    required this.title,
    required this.icon,
    required this.child,
    required this.emergencyMode,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: emergencyMode
            ? const Color(0xFF2D0808)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: emergencyMode
              ? AppColors.danger.withValues(alpha: 0.4)
              : AppColors.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
            child: Row(
              children: [
                Text(icon, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: AppTextStyles.titleLarge.copyWith(
                    color: emergencyMode ? Colors.white : null,
                  ),
                ),
              ],
            ),
          ),
          Divider(
              height: 1,
              color: emergencyMode
                  ? AppColors.danger.withValues(alpha: 0.2)
                  : AppColors.divider),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  final String name, number, icon;
  const _ContactTile(
      {required this.name, required this.number, required this.icon});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Text(icon, style: const TextStyle(fontSize: 20)),
      title: Text(name, style: AppTextStyles.titleMedium),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.safeLight,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Text(
          number,
          style: const TextStyle(
              color: AppColors.safe,
              fontWeight: FontWeight.w700,
              fontSize: 13),
        ),
      ),
      onTap: () {
        HapticFeedback.lightImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Calling $name: $number')),
        );
      },
    );
  }
}

class _QuickDocTile extends StatelessWidget {
  final DocumentModel doc;
  final VoidCallback onTap;
  const _QuickDocTile({required this.doc, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isExpired = doc.status == DocumentStatus.expired;
    final isExpiring = doc.status == DocumentStatus.expiringSoon;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: isExpired
              ? AppColors.dangerLight
              : isExpiring
                  ? AppColors.warningLight
                  : AppColors.primarySurface,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            Text(doc.category.emoji,
                style: const TextStyle(fontSize: 20)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(doc.title,
                      style: AppTextStyles.titleMedium),
                  Text(
                    doc.holderName +
                        (doc.documentNumber != null
                            ? ' · #${doc.documentNumber}'
                            : ''),
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(
              isExpired
                  ? Icons.error_outline
                  : isExpiring
                      ? Icons.schedule
                      : Icons.check_circle_outline,
              size: 16,
              color: isExpired
                  ? AppColors.danger
                  : isExpiring
                      ? AppColors.warning
                      : AppColors.safe,
            ),
          ],
        ),
      ),
    );
  }
}

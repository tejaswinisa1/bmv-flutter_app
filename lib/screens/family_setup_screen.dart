import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/family_member_model.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/family_avatar.dart';

class FamilySetupScreen extends ConsumerStatefulWidget {
  final VoidCallback onComplete;
  const FamilySetupScreen({super.key, required this.onComplete});

  @override
  ConsumerState<FamilySetupScreen> createState() => _FamilySetupScreenState();
}

class _FamilySetupScreenState extends ConsumerState<FamilySetupScreen> {
  bool _saving = false;

  Future<void> _finish() async {
    setState(() => _saving = true);
    await ref.read(storageServiceProvider).setFamilySetupComplete();
    setState(() => _saving = false);
    widget.onComplete();
  }

  void _addMember() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddMemberSheet(
        onAdd: (member) =>
            ref.read(familyMembersProvider.notifier).addMember(member),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final members = ref.watch(familyMembersProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.md),
              const Text('Set up your\nfamily vault', style: AppTextStyles.displayMedium),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Add family members so you can organise documents for each person.',
                style: AppTextStyles.bodyLarge
                    .copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xl),
              // Member list
              Expanded(
                child: members.isEmpty
                    ? const Center(
                        child: Text(
                          'No members yet.\nTap + to add your first family member.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMedium,
                        ),
                      )
                    : ListView.separated(
                        itemCount: members.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (_, i) {
                          final m = members[i];
                          return Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.lg),
                              border:
                                  Border.all(color: AppColors.divider),
                            ),
                            child: Row(
                              children: [
                                FamilyAvatar(member: m, size: 48),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(m.name,
                                          style: AppTextStyles.titleMedium),
                                      Text(
                                        m.relation.displayName +
                                            (m.age != null
                                                ? ' · ${m.age} yrs'
                                                : ''),
                                        style: AppTextStyles.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: AppColors.danger, size: 20),
                                  onPressed: () => ref
                                      .read(familyMembersProvider.notifier)
                                      .deleteMember(m.id),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              // Add button
              OutlinedButton.icon(
                onPressed: _addMember,
                icon: const Icon(Icons.add),
                label: const Text('Add family member'),
              ),
              const SizedBox(height: AppSpacing.md),
              _saving
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: members.isNotEmpty ? _finish : null,
                      child: const Text('Continue to Dashboard →'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddMemberSheet extends StatefulWidget {
  final void Function(FamilyMemberModel) onAdd;
  const _AddMemberSheet({required this.onAdd});

  @override
  State<_AddMemberSheet> createState() => _AddMemberSheetState();
}

class _AddMemberSheetState extends State<_AddMemberSheet> {
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  FamilyRelation _relation = FamilyRelation.child;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (_nameCtrl.text.trim().isEmpty) return;
    final member = FamilyMemberModel(
      id: 'fm_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameCtrl.text.trim(),
      relation: _relation,
      age: int.tryParse(_ageCtrl.text),
      createdAt: DateTime.now(),
    );
    widget.onAdd(member);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      padding:
          EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.xl + bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Add member', style: AppTextStyles.headlineMedium),
              const Spacer(),
              IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Name',
              hintText: 'e.g. Ananya',
            ),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<FamilyRelation>(
            initialValue: _relation,
            decoration: const InputDecoration(labelText: 'Relation'),
            items: FamilyRelation.values
                .map((r) => DropdownMenuItem(
                    value: r,
                    child: Text('${r.emoji} ${r.displayName}')))
                .toList(),
            onChanged: (v) => setState(() => _relation = v!),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _ageCtrl,
            decoration: const InputDecoration(
              labelText: 'Age (optional)',
              hintText: 'e.g. 14',
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: AppSpacing.xl),
          ElevatedButton(
            onPressed: _save,
            child: const Text('Add Member'),
          ),
        ],
      ),
    );
  }
}

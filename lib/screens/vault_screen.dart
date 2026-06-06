import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/document_model.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/document_card.dart';
import '../widgets/empty_state.dart';

class VaultScreen extends ConsumerStatefulWidget {
  final void Function(String) onDocumentTap;
  final VoidCallback onUpload;

  const VaultScreen({
    super.key,
    required this.onDocumentTap,
    required this.onUpload,
  });

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  static const _categories = [
    null, // All
    DocumentCategory.identity,
    DocumentCategory.finance,
    DocumentCategory.insurance,
    DocumentCategory.medical,
    DocumentCategory.education,
    DocumentCategory.property,
    DocumentCategory.bills,
    DocumentCategory.legal,
  ];

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(selectedCategoryProvider);
    final filtered = ref.watch(filteredDocumentsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Document Vault'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: widget.onUpload,
            tooltip: 'Upload document',
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search bar ────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search documents…',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          ref.read(searchQueryProvider.notifier).state = '';
                        },
                      )
                    : null,
              ),
              onChanged: (v) =>
                  ref.read(searchQueryProvider.notifier).state = v,
            ),
          ),
          // ── Category chips ────────────────────────────────────────────────
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              itemCount: _categories.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(width: AppSpacing.sm),
              itemBuilder: (_, i) {
                final cat = _categories[i];
                final active = selected == cat;
                return FilterChip(
                  label: Text(cat == null
                      ? 'All'
                      : '${cat.emoji} ${cat.displayName}'),
                  selected: active,
                  onSelected: (_) => ref
                      .read(selectedCategoryProvider.notifier)
                      .state = cat,
                  selectedColor: AppColors.primarySurface,
                  checkmarkColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: active
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontWeight:
                        active ? FontWeight.w600 : FontWeight.w400,
                    fontSize: 13,
                  ),
                );
              },
            ),
          ),
          // ── Count label ───────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: 4),
            child: Row(
              children: [
                Text(
                  '${filtered.length} document${filtered.length == 1 ? '' : 's'}',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          // ── Document grid ─────────────────────────────────────────────────
          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    emoji: '📂',
                    title: 'No documents found',
                    subtitle: selected != null
                        ? 'No ${selected.displayName} documents yet.'
                        : 'Your vault is empty. Upload your first document.',
                    actionLabel: 'Upload Document',
                    onAction: widget.onUpload,
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: AppSpacing.sm,
                      mainAxisSpacing: AppSpacing.sm,
                      childAspectRatio: 0.92,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => DocumentCard(
                      document: filtered[i],
                      onTap: () => widget.onDocumentTap(filtered[i].id),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

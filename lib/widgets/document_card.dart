import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/document_model.dart';
import '../theme/app_theme.dart';
import 'status_badge.dart';

class DocumentCard extends StatelessWidget {
  final DocumentModel document;
  final VoidCallback? onTap;

  const DocumentCard({super.key, required this.document, this.onTap});

  Color get _categoryColor {
    return switch (document.category) {
      DocumentCategory.identity => AppColors.categoryIdentity,
      DocumentCategory.finance => AppColors.categoryFinance,
      DocumentCategory.insurance => AppColors.categoryInsurance,
      DocumentCategory.medical => AppColors.categoryMedical,
      DocumentCategory.education => AppColors.categoryEducation,
      DocumentCategory.property => AppColors.categoryProperty,
      DocumentCategory.bills => AppColors.categoryBills,
      DocumentCategory.legal => AppColors.categoryLegal,
    };
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category color bar
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: _categoryColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppRadius.lg),
                  topRight: Radius.circular(AppRadius.lg),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Category icon pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _categoryColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                        child: Text(
                          document.category.emoji,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          document.category.displayName,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: _categoryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      StatusBadge(status: document.status, compact: true),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    document.title,
                    style: AppTextStyles.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    document.holderName,
                    style: AppTextStyles.bodySmall,
                  ),
                  if (document.expiryDate != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _ExpiryChip(expiryDate: document.expiryDate!),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpiryChip extends StatelessWidget {
  final DateTime expiryDate;

  const _ExpiryChip({required this.expiryDate});

  @override
  Widget build(BuildContext context) {
    final daysLeft = expiryDate.difference(DateTime.now()).inDays;
    final Color color;
    final String label;

    if (daysLeft < 0) {
      color = AppColors.danger;
      label = 'Expired ${(-daysLeft)} days ago';
    } else if (daysLeft <= 30) {
      color = AppColors.warning;
      label = 'Expires in $daysLeft days';
    } else {
      color = AppColors.textTertiary;
      label = 'Expires ${DateFormat('d MMM yyyy').format(expiryDate)}';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.schedule, size: 11, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

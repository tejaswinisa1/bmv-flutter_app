import 'package:flutter/material.dart';
import '../models/document_model.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final DocumentStatus status;
  final bool compact;

  const StatusBadge({super.key, required this.status, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final (color, bg, icon) = switch (status) {
      DocumentStatus.safe => (AppColors.safe, AppColors.safeLight, Icons.check_circle_outline),
      DocumentStatus.expiringSoon => (AppColors.warning, AppColors.warningLight, Icons.schedule),
      DocumentStatus.expired => (AppColors.danger, AppColors.dangerLight, Icons.error_outline),
      DocumentStatus.pendingReview => (AppColors.info, AppColors.infoLight, Icons.pending_outlined),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 10 : 12, color: color),
          const SizedBox(width: 4),
          Text(
            status.displayName,
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

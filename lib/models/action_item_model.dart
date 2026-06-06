// Action item model — represents a smart recommended action for the user
// Used by the Action Center screen

enum ActionPriority { critical, upcoming, opportunity }
enum ActionCategory {
  renewal,
  kyc,
  upload,
  claim,
  compliance,
  financial,
  health,
  education,
}

extension ActionPriorityExtension on ActionPriority {
  String get displayName {
    switch (this) {
      case ActionPriority.critical:
        return 'Critical';
      case ActionPriority.upcoming:
        return 'Upcoming';
      case ActionPriority.opportunity:
        return 'Opportunity';
    }
  }

  String get emoji {
    switch (this) {
      case ActionPriority.critical:
        return '🔴';
      case ActionPriority.upcoming:
        return '🟡';
      case ActionPriority.opportunity:
        return '🟢';
    }
  }
}

extension ActionCategoryExtension on ActionCategory {
  String get displayName {
    switch (this) {
      case ActionCategory.renewal:
        return 'Renewal';
      case ActionCategory.kyc:
        return 'KYC';
      case ActionCategory.upload:
        return 'Upload';
      case ActionCategory.claim:
        return 'Claim';
      case ActionCategory.compliance:
        return 'Compliance';
      case ActionCategory.financial:
        return 'Financial';
      case ActionCategory.health:
        return 'Health';
      case ActionCategory.education:
        return 'Education';
    }
  }

  String get emoji {
    switch (this) {
      case ActionCategory.renewal:
        return '🔄';
      case ActionCategory.kyc:
        return '🪪';
      case ActionCategory.upload:
        return '📤';
      case ActionCategory.claim:
        return '💰';
      case ActionCategory.compliance:
        return '✅';
      case ActionCategory.financial:
        return '📊';
      case ActionCategory.health:
        return '🏥';
      case ActionCategory.education:
        return '🎓';
    }
  }
}

class ActionItem {
  final String id;
  final String title;
  final String description;
  final String impact;
  final ActionPriority priority;
  final ActionCategory category;
  final DateTime? dueDate;
  final String? linkedDocumentId;
  final String? linkedMemberId;
  final bool isDismissed;
  final bool isCompleted;

  const ActionItem({
    required this.id,
    required this.title,
    required this.description,
    required this.impact,
    required this.priority,
    required this.category,
    this.dueDate,
    this.linkedDocumentId,
    this.linkedMemberId,
    this.isDismissed = false,
    this.isCompleted = false,
  });

  int get daysUntilDue =>
      dueDate != null ? dueDate!.difference(DateTime.now()).inDays : 999;

  ActionItem copyWith({
    String? id,
    String? title,
    String? description,
    String? impact,
    ActionPriority? priority,
    ActionCategory? category,
    DateTime? dueDate,
    String? linkedDocumentId,
    String? linkedMemberId,
    bool? isDismissed,
    bool? isCompleted,
  }) {
    return ActionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      impact: impact ?? this.impact,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      dueDate: dueDate ?? this.dueDate,
      linkedDocumentId: linkedDocumentId ?? this.linkedDocumentId,
      linkedMemberId: linkedMemberId ?? this.linkedMemberId,
      isDismissed: isDismissed ?? this.isDismissed,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

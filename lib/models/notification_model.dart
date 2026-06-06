// In-app notification model

enum NotificationType {
  renewalAlert,
  missingDocument,
  opportunityAlert,
  complianceAlert,
  reminder,
  aiInsight,
}

extension NotificationTypeExtension on NotificationType {
  String get displayName {
    switch (this) {
      case NotificationType.renewalAlert:
        return 'Renewal Alert';
      case NotificationType.missingDocument:
        return 'Missing Document';
      case NotificationType.opportunityAlert:
        return 'Opportunity';
      case NotificationType.complianceAlert:
        return 'Compliance';
      case NotificationType.reminder:
        return 'Reminder';
      case NotificationType.aiInsight:
        return 'AI Insight';
    }
  }

  String get emoji {
    switch (this) {
      case NotificationType.renewalAlert:
        return '🔄';
      case NotificationType.missingDocument:
        return '📋';
      case NotificationType.opportunityAlert:
        return '💡';
      case NotificationType.complianceAlert:
        return '⚖️';
      case NotificationType.reminder:
        return '🔔';
      case NotificationType.aiInsight:
        return '🤖';
    }
  }
}

class NotificationModel {
  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final DateTime createdAt;
  final bool isRead;
  final String? linkedDocumentId;
  final String? linkedActionId;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.isRead = false,
    this.linkedDocumentId,
    this.linkedActionId,
  });

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      title: title,
      body: body,
      type: type,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      linkedDocumentId: linkedDocumentId,
      linkedActionId: linkedActionId,
    );
  }
}

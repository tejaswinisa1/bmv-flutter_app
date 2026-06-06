// Timeline event model — used by the Family Timeline screen

enum TimelineEventType {
  documentAdded,
  documentExpiringSoon,
  documentExpired,
  documentRenewed,
  reminderSet,
  memberAdded,
  opportunityDetected,
}

extension TimelineEventTypeExtension on TimelineEventType {
  String get emoji {
    switch (this) {
      case TimelineEventType.documentAdded:
        return '📄';
      case TimelineEventType.documentExpiringSoon:
        return '⚠️';
      case TimelineEventType.documentExpired:
        return '❌';
      case TimelineEventType.documentRenewed:
        return '✅';
      case TimelineEventType.reminderSet:
        return '🔔';
      case TimelineEventType.memberAdded:
        return '👤';
      case TimelineEventType.opportunityDetected:
        return '💡';
    }
  }

  String get label {
    switch (this) {
      case TimelineEventType.documentAdded:
        return 'Added';
      case TimelineEventType.documentExpiringSoon:
        return 'Expiring Soon';
      case TimelineEventType.documentExpired:
        return 'Expired';
      case TimelineEventType.documentRenewed:
        return 'Renewed';
      case TimelineEventType.reminderSet:
        return 'Reminder';
      case TimelineEventType.memberAdded:
        return 'Member Added';
      case TimelineEventType.opportunityDetected:
        return 'Opportunity';
    }
  }
}

class TimelineEvent {
  final String id;
  final String title;
  final String? subtitle;
  final DateTime date;
  final TimelineEventType type;
  final String? linkedDocumentId;
  final String? linkedMemberId;
  final bool isFuture;

  const TimelineEvent({
    required this.id,
    required this.title,
    this.subtitle,
    required this.date,
    required this.type,
    this.linkedDocumentId,
    this.linkedMemberId,
    this.isFuture = false,
  });
}

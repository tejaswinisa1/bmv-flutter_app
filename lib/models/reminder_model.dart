// Reminder model for document expiry and renewal alerts

enum ReminderPriority { high, medium, low }
enum ReminderStatus { upcoming, completed, missed }

extension ReminderPriorityExtension on ReminderPriority {
  String get displayName {
    switch (this) {
      case ReminderPriority.high:
        return 'High';
      case ReminderPriority.medium:
        return 'Medium';
      case ReminderPriority.low:
        return 'Low';
    }
  }
}

extension ReminderStatusExtension on ReminderStatus {
  String get displayName {
    switch (this) {
      case ReminderStatus.upcoming:
        return 'Upcoming';
      case ReminderStatus.completed:
        return 'Completed';
      case ReminderStatus.missed:
        return 'Missed';
    }
  }
}

class ReminderModel {
  final String id;
  final String title;
  final String description;
  final DateTime dueDate;
  final String documentId;
  final String documentTitle;
  final ReminderPriority priority;
  final ReminderStatus status;
  final DateTime createdAt;

  const ReminderModel({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.documentId,
    required this.documentTitle,
    required this.priority,
    required this.status,
    required this.createdAt,
  });

  int get daysUntilDue => dueDate.difference(DateTime.now()).inDays;

  ReminderModel copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    String? documentId,
    String? documentTitle,
    ReminderPriority? priority,
    ReminderStatus? status,
    DateTime? createdAt,
  }) {
    return ReminderModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      documentId: documentId ?? this.documentId,
      documentTitle: documentTitle ?? this.documentTitle,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'dueDate': dueDate.toIso8601String(),
    'documentId': documentId,
    'documentTitle': documentTitle,
    'priority': priority.name,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ReminderModel.fromJson(Map<String, dynamic> j) => ReminderModel(
    id: j['id'] as String,
    title: j['title'] as String,
    description: (j['description'] as String?) ?? '',
    dueDate: DateTime.parse(j['dueDate'] as String),
    documentId: (j['documentId'] as String?) ?? '',
    documentTitle: (j['documentTitle'] as String?) ?? '',
    priority: ReminderPriority.values.firstWhere(
        (e) => e.name == j['priority'],
        orElse: () => ReminderPriority.medium),
    status: ReminderStatus.values.firstWhere(
        (e) => e.name == j['status'],
        orElse: () => ReminderStatus.upcoming),
    createdAt: DateTime.parse(j['createdAt'] as String),
  );
}

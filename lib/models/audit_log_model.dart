// Audit log model — tracks all sensitive actions for security and compliance

enum AuditAction {
  documentUploaded,
  documentViewed,
  documentDeleted,
  metadataEdited,
  familyMemberInvited,
  reminderCompleted,
  aiAccessedDocument,
  subscriptionStarted,
  subscriptionCancelled,
  accountDeleted,
  exportGenerated,
  loginSuccess,
  loginFailed,
}

extension AuditActionX on AuditAction {
  String get displayName => switch (this) {
        AuditAction.documentUploaded      => 'Document uploaded',
        AuditAction.documentViewed        => 'Document viewed',
        AuditAction.documentDeleted       => 'Document deleted',
        AuditAction.metadataEdited        => 'Metadata edited',
        AuditAction.familyMemberInvited   => 'Family member invited',
        AuditAction.reminderCompleted     => 'Reminder completed',
        AuditAction.aiAccessedDocument    => 'AI accessed document',
        AuditAction.subscriptionStarted   => 'Subscription started',
        AuditAction.subscriptionCancelled => 'Subscription cancelled',
        AuditAction.accountDeleted        => 'Account deleted',
        AuditAction.exportGenerated       => 'Export generated',
        AuditAction.loginSuccess          => 'Login successful',
        AuditAction.loginFailed           => 'Login failed',
      };

  String get emoji => switch (this) {
        AuditAction.documentUploaded      => '📤',
        AuditAction.documentViewed        => '👁️',
        AuditAction.documentDeleted       => '🗑️',
        AuditAction.metadataEdited        => '✏️',
        AuditAction.familyMemberInvited   => '👥',
        AuditAction.reminderCompleted     => '✅',
        AuditAction.aiAccessedDocument    => '🤖',
        AuditAction.subscriptionStarted   => '⭐',
        AuditAction.subscriptionCancelled => '❌',
        AuditAction.accountDeleted        => '🗑️',
        AuditAction.exportGenerated       => '📊',
        AuditAction.loginSuccess          => '🔐',
        AuditAction.loginFailed           => '⚠️',
      };
}

class AuditLogEntry {
  final String id;
  final String userId;
  final AuditAction action;
  final String? entityType;
  final String? entityId;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  const AuditLogEntry({
    required this.id,
    required this.userId,
    required this.action,
    this.entityType,
    this.entityId,
    this.metadata = const {},
    required this.createdAt,
  });
}

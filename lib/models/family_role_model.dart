// Family roles and invite model

enum FamilyRole { owner, admin, member, viewer, emergencyContact }

extension FamilyRoleX on FamilyRole {
  String get displayName => switch (this) {
        FamilyRole.owner            => 'Owner',
        FamilyRole.admin            => 'Admin',
        FamilyRole.member           => 'Member',
        FamilyRole.viewer           => 'Viewer',
        FamilyRole.emergencyContact => 'Emergency Contact',
      };

  bool get canUpload   => this == FamilyRole.owner || this == FamilyRole.admin || this == FamilyRole.member;
  bool get canEdit     => this == FamilyRole.owner || this == FamilyRole.admin;
  bool get canDelete   => this == FamilyRole.owner || this == FamilyRole.admin;
  bool get canInvite   => this == FamilyRole.owner || this == FamilyRole.admin;
  bool get canBill     => this == FamilyRole.owner;
  bool get canEmergency => true; // all roles can view emergency vault
}

class FamilyInvite {
  final String id;
  final String familyId;
  final String invitedBy;
  final String inviteEmail;
  final FamilyRole role;
  final String status; // 'pending' | 'accepted' | 'declined' | 'expired'
  final DateTime expiresAt;
  final DateTime createdAt;

  const FamilyInvite({
    required this.id,
    required this.familyId,
    required this.invitedBy,
    required this.inviteEmail,
    required this.role,
    required this.status,
    required this.expiresAt,
    required this.createdAt,
  });
}

class FamilyMemberRole {
  final String userId;
  final String familyId;
  final FamilyRole role;
  final String name;
  final String? email;
  final DateTime joinedAt;

  const FamilyMemberRole({
    required this.userId,
    required this.familyId,
    required this.role,
    required this.name,
    this.email,
    required this.joinedAt,
  });
}

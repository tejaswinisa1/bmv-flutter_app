// Family member model representing a member of the household vault

enum FamilyRelation {
  self,
  spouse,
  child,
  parent,
  sibling,
  grandparent,
  other,
}

extension FamilyRelationExtension on FamilyRelation {
  String get displayName {
    switch (this) {
      case FamilyRelation.self:
        return 'Self';
      case FamilyRelation.spouse:
        return 'Spouse';
      case FamilyRelation.child:
        return 'Child';
      case FamilyRelation.parent:
        return 'Parent';
      case FamilyRelation.sibling:
        return 'Sibling';
      case FamilyRelation.grandparent:
        return 'Grandparent';
      case FamilyRelation.other:
        return 'Other';
    }
  }

  String get emoji {
    switch (this) {
      case FamilyRelation.self:
        return '👤';
      case FamilyRelation.spouse:
        return '💑';
      case FamilyRelation.child:
        return '👶';
      case FamilyRelation.parent:
        return '👨‍👩‍👧';
      case FamilyRelation.sibling:
        return '👫';
      case FamilyRelation.grandparent:
        return '👴';
      case FamilyRelation.other:
        return '🧑';
    }
  }
}

class FamilyMemberModel {
  final String id;
  final String name;
  final FamilyRelation relation;
  final int? age;
  final String? avatarInitials;
  final DateTime createdAt;

  const FamilyMemberModel({
    required this.id,
    required this.name,
    required this.relation,
    this.age,
    this.avatarInitials,
    required this.createdAt,
  });

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length.clamp(0, 2)).toUpperCase();
  }

  FamilyMemberModel copyWith({
    String? id,
    String? name,
    FamilyRelation? relation,
    int? age,
    String? avatarInitials,
    DateTime? createdAt,
  }) {
    return FamilyMemberModel(
      id: id ?? this.id,
      name: name ?? this.name,
      relation: relation ?? this.relation,
      age: age ?? this.age,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'relation': relation.index,
      'age': age,
      'avatarInitials': avatarInitials,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory FamilyMemberModel.fromJson(Map<String, dynamic> json) {
    return FamilyMemberModel(
      id: json['id'],
      name: json['name'],
      relation: FamilyRelation.values[json['relation']],
      age: json['age'],
      avatarInitials: json['avatarInitials'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

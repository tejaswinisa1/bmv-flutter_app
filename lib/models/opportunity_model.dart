// Opportunity model — detected financial/social benefits the family may claim
// Detected by OpportunityService using rule-based logic

enum OpportunityType {
  scholarship,
  govtScheme,
  insuranceClaim,
  taxBenefit,
  warranty,
  reimbursement,
  healthBenefit,
}

extension OpportunityTypeExtension on OpportunityType {
  String get displayName {
    switch (this) {
      case OpportunityType.scholarship:
        return 'Scholarship';
      case OpportunityType.govtScheme:
        return 'Govt Scheme';
      case OpportunityType.insuranceClaim:
        return 'Insurance Claim';
      case OpportunityType.taxBenefit:
        return 'Tax Benefit';
      case OpportunityType.warranty:
        return 'Warranty';
      case OpportunityType.reimbursement:
        return 'Reimbursement';
      case OpportunityType.healthBenefit:
        return 'Health Benefit';
    }
  }

  String get emoji {
    switch (this) {
      case OpportunityType.scholarship:
        return '🎓';
      case OpportunityType.govtScheme:
        return '🏛️';
      case OpportunityType.insuranceClaim:
        return '🛡️';
      case OpportunityType.taxBenefit:
        return '📊';
      case OpportunityType.warranty:
        return '🔧';
      case OpportunityType.reimbursement:
        return '💸';
      case OpportunityType.healthBenefit:
        return '🏥';
    }
  }
}

class OpportunityModel {
  final String id;
  final String title;
  final String description;
  final String potentialBenefit;
  final OpportunityType type;
  final String? linkedMemberId;
  final String? linkedDocumentId;
  final List<String> requiredActions;
  final bool isDismissed;
  final DateTime detectedAt;

  const OpportunityModel({
    required this.id,
    required this.title,
    required this.description,
    required this.potentialBenefit,
    required this.type,
    this.linkedMemberId,
    this.linkedDocumentId,
    this.requiredActions = const [],
    this.isDismissed = false,
    required this.detectedAt,
  });

  OpportunityModel copyWith({
    bool? isDismissed,
  }) {
    return OpportunityModel(
      id: id,
      title: title,
      description: description,
      potentialBenefit: potentialBenefit,
      type: type,
      linkedMemberId: linkedMemberId,
      linkedDocumentId: linkedDocumentId,
      requiredActions: requiredActions,
      isDismissed: isDismissed ?? this.isDismissed,
      detectedAt: detectedAt,
    );
  }
}

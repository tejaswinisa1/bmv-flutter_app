// Document model representing a stored document in the vault

enum DocumentCategory {
  identity,
  finance,
  insurance,
  medical,
  education,
  property,
  bills,
  legal,
}

enum DocumentStatus {
  safe,
  expiringSoon,
  expired,
  pendingReview,
}

extension DocumentCategoryExtension on DocumentCategory {
  String get displayName {
    switch (this) {
      case DocumentCategory.identity:
        return 'Identity';
      case DocumentCategory.finance:
        return 'Finance';
      case DocumentCategory.insurance:
        return 'Insurance';
      case DocumentCategory.medical:
        return 'Medical';
      case DocumentCategory.education:
        return 'Education';
      case DocumentCategory.property:
        return 'Property';
      case DocumentCategory.bills:
        return 'Bills';
      case DocumentCategory.legal:
        return 'Legal';
    }
  }

  String get emoji {
    switch (this) {
      case DocumentCategory.identity:
        return '🪪';
      case DocumentCategory.finance:
        return '💰';
      case DocumentCategory.insurance:
        return '🛡️';
      case DocumentCategory.medical:
        return '🏥';
      case DocumentCategory.education:
        return '🎓';
      case DocumentCategory.property:
        return '🏠';
      case DocumentCategory.bills:
        return '📄';
      case DocumentCategory.legal:
        return '⚖️';
    }
  }
}

extension DocumentStatusExtension on DocumentStatus {
  String get displayName {
    switch (this) {
      case DocumentStatus.safe:
        return 'Safe';
      case DocumentStatus.expiringSoon:
        return 'Expiring Soon';
      case DocumentStatus.expired:
        return 'Expired';
      case DocumentStatus.pendingReview:
        return 'Pending Review';
    }
  }
}

class DocumentModel {
  final String id;
  final String title;
  final String holderName;
  final String familyMemberId;
  final DocumentCategory category;
  final String? documentNumber;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final DocumentStatus status;
  final String? filePath;
  final String? thumbnailPath;
  final double? confidenceScore; // OCR confidence 0.0 - 1.0
  final bool isVerified;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? notes;

  const DocumentModel({
    required this.id,
    required this.title,
    required this.holderName,
    required this.familyMemberId,
    required this.category,
    this.documentNumber,
    this.issueDate,
    this.expiryDate,
    required this.status,
    this.filePath,
    this.thumbnailPath,
    this.confidenceScore,
    this.isVerified = false,
    required this.createdAt,
    required this.updatedAt,
    this.notes,
  });

  /// Compute status dynamically based on expiry date
  static DocumentStatus computeStatus(DateTime? expiryDate) {
    if (expiryDate == null) return DocumentStatus.safe;
    final now = DateTime.now();
    final diff = expiryDate.difference(now).inDays;
    if (diff < 0) return DocumentStatus.expired;
    if (diff <= 30) return DocumentStatus.expiringSoon;
    return DocumentStatus.safe;
  }

  DocumentModel copyWith({
    String? id,
    String? title,
    String? holderName,
    String? familyMemberId,
    DocumentCategory? category,
    String? documentNumber,
    DateTime? issueDate,
    DateTime? expiryDate,
    DocumentStatus? status,
    String? filePath,
    String? thumbnailPath,
    double? confidenceScore,
    bool? isVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? notes,
  }) {
    return DocumentModel(
      id: id ?? this.id,
      title: title ?? this.title,
      holderName: holderName ?? this.holderName,
      familyMemberId: familyMemberId ?? this.familyMemberId,
      category: category ?? this.category,
      documentNumber: documentNumber ?? this.documentNumber,
      issueDate: issueDate ?? this.issueDate,
      expiryDate: expiryDate ?? this.expiryDate,
      status: status ?? this.status,
      filePath: filePath ?? this.filePath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'holderName': holderName,
      'familyMemberId': familyMemberId,
      'category': category.index,
      'documentNumber': documentNumber,
      'issueDate': issueDate?.toIso8601String(),
      'expiryDate': expiryDate?.toIso8601String(),
      'status': status.index,
      'filePath': filePath,
      'thumbnailPath': thumbnailPath,
      'confidenceScore': confidenceScore,
      'isVerified': isVerified,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'notes': notes,
    };
  }

  factory DocumentModel.fromJson(Map<String, dynamic> json) {
    return DocumentModel(
      id: json['id'],
      title: json['title'],
      holderName: json['holderName'],
      familyMemberId: json['familyMemberId'],
      category: DocumentCategory.values[json['category']],
      documentNumber: json['documentNumber'],
      issueDate: json['issueDate'] != null
          ? DateTime.parse(json['issueDate'])
          : null,
      expiryDate: json['expiryDate'] != null
          ? DateTime.parse(json['expiryDate'])
          : null,
      status: DocumentStatus.values[json['status']],
      filePath: json['filePath'],
      thumbnailPath: json['thumbnailPath'],
      confidenceScore: json['confidenceScore']?.toDouble(),
      isVerified: json['isVerified'] ?? false,
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
      notes: json['notes'],
    );
  }
}

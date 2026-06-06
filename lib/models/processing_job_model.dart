// Document processing pipeline status model

enum ProcessingStatus {
  uploaded,
  ocrProcessing,
  textExtracted,
  metadataExtracted,
  summaryGenerated,
  embeddingGenerated,
  ready,
  needsReview,
  failed,
}

extension ProcessingStatusX on ProcessingStatus {
  String get displayName => switch (this) {
        ProcessingStatus.uploaded           => 'Uploaded',
        ProcessingStatus.ocrProcessing      => 'OCR Processing',
        ProcessingStatus.textExtracted      => 'Text Extracted',
        ProcessingStatus.metadataExtracted  => 'Metadata Extracted',
        ProcessingStatus.summaryGenerated   => 'Summary Generated',
        ProcessingStatus.embeddingGenerated => 'Embedding Generated',
        ProcessingStatus.ready              => 'Ready',
        ProcessingStatus.needsReview        => 'Needs Review',
        ProcessingStatus.failed             => 'Failed',
      };

  String get emoji => switch (this) {
        ProcessingStatus.uploaded           => '📤',
        ProcessingStatus.ocrProcessing      => '🔍',
        ProcessingStatus.textExtracted      => '📝',
        ProcessingStatus.metadataExtracted  => '🏷️',
        ProcessingStatus.summaryGenerated   => '📋',
        ProcessingStatus.embeddingGenerated => '🧠',
        ProcessingStatus.ready              => '✅',
        ProcessingStatus.needsReview        => '⚠️',
        ProcessingStatus.failed             => '❌',
      };

  bool get isComplete => this == ProcessingStatus.ready;
  bool get isError    => this == ProcessingStatus.failed;
  bool get isInProgress => index >= 1 && index <= 5;

  int get stepNumber => index + 1;
  static int get totalSteps => 7; // uploaded → ready
}

class ProcessingJob {
  final String id;
  final String documentId;
  final ProcessingStatus status;
  final String? errorMessage;
  final double? ocrConfidence;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProcessingJob({
    required this.id,
    required this.documentId,
    required this.status,
    this.errorMessage,
    this.ocrConfidence,
    required this.createdAt,
    required this.updatedAt,
  });

  ProcessingJob copyWith({ProcessingStatus? status, String? errorMessage}) =>
      ProcessingJob(
        id: id,
        documentId: documentId,
        status: status ?? this.status,
        errorMessage: errorMessage ?? this.errorMessage,
        ocrConfidence: ocrConfidence,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );
}

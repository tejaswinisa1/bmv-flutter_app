// Mock OCR / AI extraction service
// TODO: Replace with real OCR integration (e.g., Google ML Kit, Tesseract, or
//       a cloud OCR API like Google Cloud Vision or AWS Textract)

import 'dart:async';
import '../models/document_model.dart';

class ExtractedDocumentData {
  final String? documentType;
  final String? holderName;
  final String? documentNumber;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final DocumentCategory? category;
  final double confidenceScore;

  const ExtractedDocumentData({
    this.documentType,
    this.holderName,
    this.documentNumber,
    this.issueDate,
    this.expiryDate,
    this.category,
    this.confidenceScore = 0.9,
  });
}

class MockOcrService {
  /// Simulates an AI document extraction with a delay to mimic real processing.
  /// TODO: Replace with actual OCR + entity extraction API call.
  static Future<ExtractedDocumentData> extractDocument(String filePath) async {
    // Simulate processing delay
    await Future.delayed(const Duration(seconds: 3));

    // Return mock extracted data based on random selection of document types
    final mockResults = [
      ExtractedDocumentData(
        documentType: 'Aadhaar Card',
        holderName: 'Ravi Kumar',
        documentNumber: 'XXXX XXXX 4521',
        issueDate: DateTime(2020, 3, 15),
        expiryDate: null,
        category: DocumentCategory.identity,
        confidenceScore: 0.96,
      ),
      ExtractedDocumentData(
        documentType: 'Insurance Policy',
        holderName: 'Ravi Kumar',
        documentNumber: 'INS-2024-001',
        issueDate: DateTime(2024, 1, 1),
        expiryDate: DateTime.now().add(const Duration(days: 365)),
        category: DocumentCategory.insurance,
        confidenceScore: 0.91,
      ),
      ExtractedDocumentData(
        documentType: 'Electricity Bill',
        holderName: 'Home',
        documentNumber: 'BESCOM-2024-001',
        issueDate: DateTime.now().subtract(const Duration(days: 5)),
        expiryDate: DateTime.now().add(const Duration(days: 15)),
        category: DocumentCategory.bills,
        confidenceScore: 0.88,
      ),
    ];

    // Return first mock result as default
    return mockResults[0];
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:bharat_memory_vault/services/intelligence/missing_document_engine.dart';
import 'package:bharat_memory_vault/models/document_model.dart';

DocumentModel _doc(DocumentCategory category, String title) {
  final now = DateTime.now();
  return DocumentModel(
    id: 'doc_${title.hashCode}',
    title: title,
    holderName: 'Test',
    familyMemberId: 'fm1',
    category: category,
    status: DocumentStatus.safe,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('MissingDocumentEngine.check — passport_renewal', () {
    test('completion >= 50% when aadhaar + address proof + cert present', () {
      final docs = [
        _doc(DocumentCategory.identity, 'Aadhaar Card'),
        _doc(DocumentCategory.bills, 'Electricity Bill'),
        _doc(DocumentCategory.education, 'School Certificate'),
      ];
      final result = MissingDocumentEngine.check(
        templateKey: 'passport_renewal',
        memberDocuments: docs,
      );
      expect(result.completionPercent, greaterThanOrEqualTo(50));
      expect(result.present.isNotEmpty, true);
    });

    test('0% when no documents', () {
      final result = MissingDocumentEngine.check(
        templateKey: 'passport_renewal',
        memberDocuments: [],
      );
      expect(result.completionPercent, 0.0);
      expect(result.missing.length, result.required.length);
    });

    test('missing list matches required minus present', () {
      final docs = [_doc(DocumentCategory.identity, 'Aadhaar Card')];
      final result = MissingDocumentEngine.check(
        templateKey: 'passport_renewal',
        memberDocuments: docs,
      );
      expect(result.present.length + result.missing.length,
          result.required.length);
    });
  });

  group('MissingDocumentEngine.check — scholarship', () {
    test('aadhaar + marksheet increases completion', () {
      final docs = [
        _doc(DocumentCategory.identity, 'Aadhaar Card'),
        _doc(DocumentCategory.education, 'Marksheet'),
      ];
      final result = MissingDocumentEngine.check(
        templateKey: 'scholarship',
        memberDocuments: docs,
      );
      expect(result.completionPercent, greaterThan(0));
      expect(result.present, isNotEmpty);
    });
  });

  group('MissingDocumentEngine.check — unknown template', () {
    test('returns empty result for unknown key', () {
      final result = MissingDocumentEngine.check(
        templateKey: 'nonexistent_template',
        memberDocuments: [],
      );
      expect(result.templateName, 'Unknown');
      expect(result.completionPercent, 0);
    });
  });

  group('MissingDocumentEngine — completionPercent', () {
    test('is between 0 and 100', () {
      final docs = [_doc(DocumentCategory.identity, 'PAN Card')];
      final result = MissingDocumentEngine.check(
        templateKey: 'passport_renewal',
        memberDocuments: docs,
      );
      expect(result.completionPercent, inInclusiveRange(0.0, 100.0));
    });
  });
}

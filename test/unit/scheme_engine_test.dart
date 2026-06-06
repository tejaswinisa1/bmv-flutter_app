import 'package:flutter_test/flutter_test.dart';
import 'package:bharat_memory_vault/services/intelligence/scheme_engine.dart';
import 'package:bharat_memory_vault/models/document_model.dart';
import 'package:bharat_memory_vault/models/family_member_model.dart';

FamilyMemberModel _member({
  String id = 'fm1', String name = 'Test', FamilyRelation relation = FamilyRelation.self, int age = 30,
}) => FamilyMemberModel(id: id, name: name, relation: relation, age: age, createdAt: DateTime.now());

DocumentModel _doc(DocumentCategory category, String title) {
  final now = DateTime.now();
  return DocumentModel(
    id: 'doc_${title.hashCode}', title: title, holderName: 'Test',
    familyMemberId: 'fm1', category: category,
    status: DocumentStatus.safe, createdAt: now, updatedAt: now,
  );
}

void main() {
  group('SchemeEngine.checkAll', () {
    test('student under 25 gets scholarship scheme', () {
      final member = _member(relation: FamilyRelation.child, age: 17);
      final results = SchemeEngine.checkAll(member: member, memberDocuments: []);
      expect(results.any((r) => r.name.contains('Scholarship')), true);
    });

    test('adult 30 years does not get scholarship', () {
      final member = _member(age: 30);
      final results = SchemeEngine.checkAll(member: member, memberDocuments: []);
      expect(results.any((r) => r.name.contains('Scholarship')), false);
    });

    test('senior citizen age 65 gets senior benefits', () {
      final member = _member(age: 65, relation: FamilyRelation.grandparent);
      final results = SchemeEngine.checkAll(member: member, memberDocuments: []);
      expect(results.any((r) => r.name.contains('Senior')), true);
    });

    test('all members get PM-JAY check', () {
      final member = _member(age: 42);
      final results = SchemeEngine.checkAll(member: member, memberDocuments: []);
      expect(results.any((r) => r.name.contains('Ayushman')), true);
    });

    test('eligible when all required docs are present', () {
      final docs = [
        _doc(DocumentCategory.identity, 'Aadhaar Card'),
        _doc(DocumentCategory.education, 'Marksheet / Report Card'),
        _doc(DocumentCategory.finance,   'Income Certificate'),
        _doc(DocumentCategory.finance,   'Bank Passbook'),
        _doc(DocumentCategory.education, 'Bonafide Certificate'),
      ];
      final member = _member(relation: FamilyRelation.child, age: 19);
      final results = SchemeEngine.checkAll(member: member, memberDocuments: docs);
      final scholarship = results.firstWhere((r) => r.name.contains('Scholarship'));
      expect(scholarship.eligibility, SchemeEligibility.eligible);
      expect(scholarship.missingDocuments.isEmpty, true);
      expect(scholarship.completionPercent, 100);
    });

    test('missingDocuments when docs absent', () {
      final member = _member(relation: FamilyRelation.child, age: 19);
      final results = SchemeEngine.checkAll(member: member, memberDocuments: []);
      final scholarship = results.firstWhere((r) => r.name.contains('Scholarship'));
      expect(scholarship.missingDocuments, isNotEmpty);
      expect(scholarship.completionPercent, lessThan(100));
    });

    test('completionPercent between 0 and 100', () {
      final member = _member(age: 42);
      final results = SchemeEngine.checkAll(member: member, memberDocuments: []);
      for (final r in results) {
        expect(r.completionPercent, inInclusiveRange(0, 100));
      }
    });

    test('all results have non-empty applicationSteps', () {
      final member = _member(age: 42);
      final results = SchemeEngine.checkAll(member: member, memberDocuments: []);
      for (final r in results) {
        expect(r.applicationSteps, isNotEmpty);
      }
    });
  });
}

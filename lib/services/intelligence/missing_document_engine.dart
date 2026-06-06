// Missing Document Engine — defines requirement templates for common workflows
// Each template specifies what documents are needed and checks which are present.

import '../../models/document_model.dart';
import '../../models/family_member_model.dart';

class RequirementTemplate {
  final String name;
  final List<String> requiredDocuments;
  const RequirementTemplate(this.name, this.requiredDocuments);
}

class MissingDocumentResult {
  final String templateName;
  final List<String> required;
  final List<String> present;
  final List<String> missing;
  final double completionPercent;

  const MissingDocumentResult({
    required this.templateName,
    required this.required,
    required this.present,
    required this.missing,
    required this.completionPercent,
  });
}

class MissingDocumentEngine {
  // ── Requirement Templates ──────────────────────────────────────────────────
  static const Map<String, RequirementTemplate> templates = {
    'passport_renewal': RequirementTemplate('Passport Renewal', [
      'Aadhaar Card',
      'Address Proof (Utility Bill or Bank Statement)',
      'Old Passport',
      'Passport Photo',
    ]),
    'scholarship': RequirementTemplate('Scholarship Application', [
      'Aadhaar Card',
      'Income Certificate',
      'Marksheet / Report Card',
      'Bank Passbook / Account Details',
      'Bonafide Certificate',
    ]),
    'insurance_claim': RequirementTemplate('Health Insurance Claim', [
      'Insurance Policy Document',
      'Hospital Bill / Invoice',
      'Discharge Summary',
      'Prescription / Medical Reports',
      'Aadhaar Card / ID Proof',
    ]),
    'home_loan': RequirementTemplate('Home Loan Application', [
      'Aadhaar Card',
      'PAN Card',
      'Bank Statement (6 months)',
      'ITR / Form 16',
      'Property Documents',
    ]),
    'driving_license_renewal': RequirementTemplate('Driving License Renewal', [
      'Aadhaar Card',
      'Old Driving License',
      'Medical Certificate',
    ]),
    'senior_citizen_benefits': RequirementTemplate('Senior Citizen Benefits', [
      'Aadhaar Card',
      'Age Proof / Birth Certificate',
      'Senior Citizen ID Card',
      'Bank Account Details',
    ]),
  };

  // ── Check completion for a member ─────────────────────────────────────────
  static MissingDocumentResult check({
    required String templateKey,
    required List<DocumentModel> memberDocuments,
  }) {
    final template = templates[templateKey];
    if (template == null) {
      return const MissingDocumentResult(
        templateName: 'Unknown',
        required: [],
        present: [],
        missing: [],
        completionPercent: 0,
      );
    }

    final docTitles = memberDocuments.map((d) => d.title.toLowerCase()).toSet();
    final docCategories = memberDocuments.map((d) => d.category).toSet();

    final present = <String>[];
    final missing = <String>[];

    for (final req in template.requiredDocuments) {
      final reqLower = req.toLowerCase();
      // Fuzzy matching: check title OR category keywords
      final found = docTitles.any((t) => t.contains(reqLower) ||
              reqLower.contains(t)) ||
          _categoryMatches(req, docCategories);
      if (found) {
        present.add(req);
      } else {
        missing.add(req);
      }
    }

    final pct = template.requiredDocuments.isEmpty
        ? 100.0
        : (present.length / template.requiredDocuments.length) * 100;

    return MissingDocumentResult(
      templateName: template.name,
      required: template.requiredDocuments,
      present: present,
      missing: missing,
      completionPercent: pct,
    );
  }

  // ── Check all templates for a member ───────────────────────────────────────
  static Map<String, MissingDocumentResult> checkAll({
    required FamilyMemberModel member,
    required List<DocumentModel> memberDocuments,
  }) {
    final results = <String, MissingDocumentResult>{};
    // Passport: all adults
    results['passport_renewal'] = check(
        templateKey: 'passport_renewal', memberDocuments: memberDocuments);

    // Scholarship: children/students under 25
    if ((member.age ?? 99) < 25 &&
        (member.relation == FamilyRelation.child ||
            member.relation == FamilyRelation.sibling)) {
      results['scholarship'] = check(
          templateKey: 'scholarship', memberDocuments: memberDocuments);
    }
    // Senior citizen: age >= 60
    if ((member.age ?? 0) >= 60) {
      results['senior_citizen_benefits'] = check(
          templateKey: 'senior_citizen_benefits',
          memberDocuments: memberDocuments);
    }
    return results;
  }

  static bool _categoryMatches(
      String req, Set<DocumentCategory> categories) {
    final r = req.toLowerCase();
    if (r.contains('aadhaar') || r.contains('id proof') || r.contains('identity')) {
      return categories.contains(DocumentCategory.identity);
    }
    if (r.contains('insurance') || r.contains('policy')) {
      return categories.contains(DocumentCategory.insurance);
    }
    if (r.contains('bill') || r.contains('utility')) {
      return categories.contains(DocumentCategory.bills);
    }
    if (r.contains('bank') || r.contains('itr') || r.contains('form 16') || r.contains('statement')) {
      return categories.contains(DocumentCategory.finance);
    }
    if (r.contains('medical') || r.contains('prescription') || r.contains('discharge')) {
      return categories.contains(DocumentCategory.medical);
    }
    if (r.contains('marksheet') || r.contains('certificate') || r.contains('bonafide')) {
      return categories.contains(DocumentCategory.education);
    }
    if (r.contains('property') || r.contains('deed')) {
      return categories.contains(DocumentCategory.property);
    }
    return false;
  }
}

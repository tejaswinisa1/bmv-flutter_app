// Government Scheme Engine V1 — rule-based eligibility detection
// TODO: Replace static rules with live data from scheme_rules Supabase table.

import '../../models/document_model.dart';
import '../../models/family_member_model.dart';

enum SchemeEligibility { eligible, maybeEligible, missingDocuments, notEligible }

class SchemeResult {
  final String name;
  final String category;
  final String description;
  final SchemeEligibility eligibility;
  final List<String> requiredDocuments;
  final List<String> missingDocuments;
  final List<String> applicationSteps;
  final String? sourceUrl;
  final double confidence;

  const SchemeResult({
    required this.name,
    required this.category,
    required this.description,
    required this.eligibility,
    required this.requiredDocuments,
    required this.missingDocuments,
    required this.applicationSteps,
    this.sourceUrl,
    required this.confidence,
  });

  int get completionPercent {
    if (requiredDocuments.isEmpty) return 100;
    final have = requiredDocuments.length - missingDocuments.length;
    return ((have / requiredDocuments.length) * 100).round();
  }
}

class SchemeEngine {
  // ── Check eligibility for all applicable schemes ─────────────────────────
  static List<SchemeResult> checkAll({
    required FamilyMemberModel member,
    required List<DocumentModel> memberDocuments,
  }) {
    final results = <SchemeResult>[];

    // Rule 1: NSP Scholarship (students under 25)
    if ((member.age ?? 99) < 25 &&
        (member.relation == FamilyRelation.child ||
            member.relation == FamilyRelation.sibling ||
            member.relation == FamilyRelation.self)) {
      results.add(_checkScholarship(memberDocuments));
    }

    // Rule 2: PM-JAY Ayushman Bharat (all members)
    results.add(_checkPmjay(memberDocuments));

    // Rule 3: Senior citizen benefits (age >= 60)
    if ((member.age ?? 0) >= 60) {
      results.add(_checkSeniorCitizenScheme(memberDocuments));
    }

    // Rule 4: Education fee reimbursement (children in school)
    if ((member.age ?? 99) < 22 &&
        member.relation == FamilyRelation.child) {
      results.add(_checkEducationReimbursement(memberDocuments));
    }

    return results.where((r) => r.eligibility != SchemeEligibility.notEligible).toList();
  }

  // ── Individual scheme checks ──────────────────────────────────────────────

  static SchemeResult _checkScholarship(List<DocumentModel> docs) {
    const required = [
      'Aadhaar Card',
      'Marksheet / Report Card',
      'Income Certificate',
      'Bank Passbook',
      'Bonafide Certificate',
    ];
    final missing = _findMissing(docs, required);
    return SchemeResult(
      name: 'NSP Post-Matric Scholarship',
      category: 'Education',
      description: 'National Scholarship Portal scholarship for students. '
          'Up to ₹75,000/year for eligible students.',
      eligibility: missing.isEmpty
          ? SchemeEligibility.eligible
          : missing.length <= 2
              ? SchemeEligibility.maybeEligible
              : SchemeEligibility.missingDocuments,
      requiredDocuments: required,
      missingDocuments: missing,
      applicationSteps: [
        'Check eligibility on scholarships.gov.in',
        'Create an account on NSP portal',
        'Fill application form before October deadline',
        'Upload all required documents',
        'Submit and track application status',
      ],
      sourceUrl: 'https://scholarships.gov.in',
      confidence: 0.88,
    );
  }

  static SchemeResult _checkPmjay(List<DocumentModel> docs) {
    const required = ['Aadhaar Card', 'Ration Card or Income Proof'];
    final missing = _findMissing(docs, required);
    return SchemeResult(
      name: 'PM-JAY Ayushman Bharat',
      category: 'Health',
      description: 'Free health coverage up to ₹5 lakh/year for eligible families. '
          'Covers hospitalisation at empanelled hospitals.',
      eligibility: missing.isEmpty
          ? SchemeEligibility.eligible
          : SchemeEligibility.missingDocuments,
      requiredDocuments: required,
      missingDocuments: missing,
      applicationSteps: [
        'Check eligibility at pmjay.gov.in or call 14555',
        'Visit nearest empanelled hospital',
        'Show Aadhaar card at hospital counter',
        'Free treatment will be provided if eligible',
      ],
      sourceUrl: 'https://pmjay.gov.in',
      confidence: 0.82,
    );
  }

  static SchemeResult _checkSeniorCitizenScheme(List<DocumentModel> docs) {
    const required = ['Aadhaar Card', 'Age Proof', 'Bank Account Details'];
    final missing = _findMissing(docs, required);
    return SchemeResult(
      name: 'Senior Citizen Health Benefits',
      category: 'Health',
      description: 'Multiple schemes for citizens above 60 — subsidised '
          'medicines, health insurance, travel concessions.',
      eligibility: missing.isEmpty
          ? SchemeEligibility.eligible
          : SchemeEligibility.missingDocuments,
      requiredDocuments: required,
      missingDocuments: missing,
      applicationSteps: [
        'Apply for Senior Citizen card at District Collector office',
        'Register on IRDAI senior citizen insurance portal',
        'Apply for railway/bus senior citizen concession card',
      ],
      sourceUrl: 'https://irdai.gov.in',
      confidence: 0.79,
    );
  }

  static SchemeResult _checkEducationReimbursement(List<DocumentModel> docs) {
    const required = ['Aadhaar Card', 'School Admission Receipt', 'Marksheet'];
    final missing = _findMissing(docs, required);
    return SchemeResult(
      name: 'Education Fee Reimbursement',
      category: 'Education',
      description: 'State government schemes for fee reimbursement for students '
          'from lower-income families.',
      eligibility: missing.isEmpty
          ? SchemeEligibility.maybeEligible
          : SchemeEligibility.missingDocuments,
      requiredDocuments: required,
      missingDocuments: missing,
      applicationSteps: [
        'Check your state government education portal',
        'Apply through school/college administration',
        'Submit income certificate and Aadhaar',
      ],
      sourceUrl: 'https://education.gov.in',
      confidence: 0.72,
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  static List<String> _findMissing(
      List<DocumentModel> docs, List<String> required) {
    final docTitles = docs.map((d) => d.title.toLowerCase()).toSet();
    final docCategories = docs.map((d) => d.category).toSet();

    return required.where((req) {
      final r = req.toLowerCase();
      // Check title match
      if (docTitles.any((t) => t.contains(r) || r.contains(t))) return false;
      // Check category match
      if (r.contains('aadhaar') || r.contains('pan') || r.contains('id proof')) {
        if (docCategories.contains(DocumentCategory.identity)) return false;
      }
      if (r.contains('bank') || r.contains('income') || r.contains('receipt')) {
        if (docCategories.contains(DocumentCategory.finance)) return false;
      }
      if (r.contains('marksheet') || r.contains('school') || r.contains('bonafide')) {
        if (docCategories.contains(DocumentCategory.education)) return false;
      }
      return true;
    }).toList();
  }
}

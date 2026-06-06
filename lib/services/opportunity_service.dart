import '../models/document_model.dart';
import '../models/family_member_model.dart';
import '../models/opportunity_model.dart';
class OpportunityService {
  static List<OpportunityModel> detect({
    required List<DocumentModel> documents,
    required List<FamilyMemberModel> members,
  }) {
    final opportunities = <OpportunityModel>[];
    final categories = documents.map((d) => d.category).toSet();
    final students = members.where(
      (m) =>
          (m.relation == FamilyRelation.child ||
              m.relation == FamilyRelation.sibling) &&
          (m.age ?? 99) < 25,
    );
    for (final student in students) {
      final hasSomeDocs = documents.any((d) => d.familyMemberId == student.id);
      if (hasSomeDocs) {
        opportunities.add(OpportunityModel(
          id: 'opp_scholarship_${student.id}',
          title: 'Scholarship Opportunity Detected',
          description:
              '${student.name.split(" ").first} may be eligible for NSP, state scholarships, or merit-based awards.',
          potentialBenefit: 'Up to ₹75,000/year',
          type: OpportunityType.scholarship,
          linkedMemberId: student.id,
          requiredActions: [
            'Gather marksheets & bonafide certificate',
            'Apply on scholarships.gov.in',
          ],
          detectedAt: DateTime.now(),
        ));
      }
    }
    final hasHealthInsurance =
        documents.any((d) => d.category == DocumentCategory.insurance && d.title.toLowerCase().contains('health'));
    final hasMedicalReport =
        documents.any((d) => d.category == DocumentCategory.medical);
    if (hasHealthInsurance && hasMedicalReport) {
      opportunities.add(OpportunityModel(
        id: 'opp_insurance_claim',
        title: 'Possible Insurance Reimbursement',
        description:
            'You have health insurance and medical reports on file. Check if any medical expenses are eligible for reimbursement.',
        potentialBenefit: 'Potential ₹10,000–₹50,000',
        type: OpportunityType.insuranceClaim,
        requiredActions: [
          'Review medical bills from last 6 months',
          'Submit claim form with reports',
        ],
        detectedAt: DateTime.now(),
      ));
    }
    final seniors = members.where(
      (m) =>
          (m.relation == FamilyRelation.grandparent ||
              m.relation == FamilyRelation.parent) &&
          (m.age ?? 0) >= 60,
    );
    for (final senior in seniors) {
      opportunities.add(OpportunityModel(
        id: 'opp_ayushman_${senior.id}',
        title: 'Ayushman Bharat Eligibility',
        description:
            '${senior.name.split(" ").first} may qualify for PM-JAY health coverage up to ₹5 lakh/year.',
        potentialBenefit: '₹5 lakh health coverage/year',
        type: OpportunityType.govtScheme,
        linkedMemberId: senior.id,
        requiredActions: [
          'Check eligibility on pmjay.gov.in',
          'Apply with Aadhaar and income proof',
        ],
        detectedAt: DateTime.now(),
      ));
    }
    if (categories.contains(DocumentCategory.property)) {
      opportunities.add(OpportunityModel(
        id: 'opp_property_tax',
        title: 'Home Loan Tax Benefit (80C/24B)',
        description:
            'Property owners can claim deductions on home loan principal and interest under Sections 80C and 24B.',
        potentialBenefit: 'Save ₹1.5–3.5 lakh in taxes',
        type: OpportunityType.taxBenefit,
        requiredActions: [
          'Collect home loan certificate from bank',
          'Attach during ITR filing',
        ],
        detectedAt: DateTime.now(),
      ));
    }
    for (final member in members) {
      if (member.id == 'fm_home') continue;
      final memberDocs = documents.where((d) => d.familyMemberId == member.id);
      final hasIdentity = memberDocs
          .any((d) => d.category == DocumentCategory.identity);
      if (!hasIdentity) {
        opportunities.add(OpportunityModel(
          id: 'opp_kyc_${member.id}',
          title: 'Complete KYC for ${member.name.split(" ").first}',
          description:
              '${member.name.split(" ").first} has no identity document. Adding Aadhaar/PAN enables financial services and govt benefits.',
          potentialBenefit: 'Unlock all govt schemes',
          type: OpportunityType.govtScheme,
          linkedMemberId: member.id,
          requiredActions: ['Upload Aadhaar or PAN card'],
          detectedAt: DateTime.now(),
        ));
      }
    }
    return opportunities;
  }
}

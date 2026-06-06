// Knowledge Graph Service — local in-memory graph of family document relationships
// Entities: FamilyMember, Document, Deadline, Action, Eligibility
// Relationships: owns, expires, requires, enables
// TODO: Persist graph to SQLite/Hive for production

import '../models/document_model.dart';
import '../models/family_member_model.dart';
import '../models/reminder_model.dart';
import '../models/action_item_model.dart';
import '../models/timeline_event_model.dart';

class KnowledgeGraphService {
  List<DocumentModel> _documents = [];
  List<FamilyMemberModel> _members = [];

  void update({
    required List<DocumentModel> documents,
    required List<FamilyMemberModel> members,
    required List<ReminderModel> reminders,
  }) {
    _documents = documents;
    _members = members;
    // reminders available for future reminder-graph queries
  }

  // ─── Graph Queries ───────────────────────────────────────────────────────────

  /// Documents owned by a specific family member
  List<DocumentModel> getDocumentsByPerson(String memberId) {
    return _documents.where((d) => d.familyMemberId == memberId).toList();
  }

  /// Documents expiring within [days] days
  List<DocumentModel> getExpiringDocuments({int days = 30}) {
    final cutoff = DateTime.now().add(Duration(days: days));
    return _documents.where((d) {
      if (d.expiryDate == null) return false;
      return d.expiryDate!.isBefore(cutoff);
    }).toList()
      ..sort((a, b) => a.expiryDate!.compareTo(b.expiryDate!));
  }

  /// Documents that have already expired
  List<DocumentModel> getExpiredDocuments() {
    return _documents
        .where((d) => d.status == DocumentStatus.expired)
        .toList();
  }

  /// Determine which key documents are missing per member
  /// Returns map: memberId → list of missing document titles
  Map<String, List<String>> getMissingDocuments() {
    final missing = <String, List<String>>{};
    for (final member in _members) {
      if (member.id == 'fm_home') continue;
      final memberDocs = getDocumentsByPerson(member.id);
      final categories =
          memberDocs.map((d) => d.category).toSet();
      final missingList = <String>[];

      // Every adult should have identity documents
      if (!categories.contains(DocumentCategory.identity)) {
        missingList.add('Aadhaar / PAN Card');
      }
      // Everyone should have at least one insurance
      if (!categories.contains(DocumentCategory.insurance)) {
        missingList.add('Health Insurance');
      }
      // Adults over 40 should have medical reports
      if ((member.age ?? 0) > 40 &&
          !categories.contains(DocumentCategory.medical)) {
        missingList.add('Health Checkup Report');
      }
      // Children should have education docs
      if (member.relation == FamilyRelation.child &&
          !categories.contains(DocumentCategory.education)) {
        missingList.add('School / Education Certificate');
      }
      if (missingList.isNotEmpty) {
        missing[member.id] = missingList;
      }
    }
    return missing;
  }

  /// Document completeness score 0–100 for a member
  int completenessScore(String memberId) {
    final member =
        _members.firstWhere((m) => m.id == memberId, orElse: () => _members.first);
    final memberDocs = getDocumentsByPerson(memberId);
    final categories = memberDocs.map((d) => d.category).toSet();

    final required = <DocumentCategory>[
      DocumentCategory.identity,
      DocumentCategory.insurance,
    ];
    if ((member.age ?? 0) > 40) required.add(DocumentCategory.medical);
    if (member.relation == FamilyRelation.child) {
      required.add(DocumentCategory.education);
    }

    if (required.isEmpty) return 100;
    final present = required.where((c) => categories.contains(c)).length;
    return ((present / required.length) * 100).round();
  }

  /// Family-wide completeness
  int familyCompletenessScore() {
    final realMembers = _members.where((m) => m.id != 'fm_home').toList();
    if (realMembers.isEmpty) return 0;
    final scores = realMembers.map((m) => completenessScore(m.id));
    return scores.reduce((a, b) => a + b) ~/ realMembers.length;
  }

  /// Overall family health score (weighted: completeness + no expired + no missing)
  int familyHealthScore() {
    final completeness = familyCompletenessScore();
    final expiredCount = getExpiredDocuments().length;
    final expiringSoonCount = getExpiringDocuments(days: 30).length;
    final missingCount =
        getMissingDocuments().values.fold(0, (s, l) => s + l.length);

    int score = completeness;
    score -= (expiredCount * 10).clamp(0, 30);
    score -= (expiringSoonCount * 5).clamp(0, 20);
    score -= (missingCount * 5).clamp(0, 20);
    return score.clamp(0, 100);
  }

  /// Compliance score — % of non-expired critical documents
  int complianceScore() {
    final critical = _documents.where(
      (d) =>
          d.category == DocumentCategory.identity ||
          d.category == DocumentCategory.insurance,
    );
    if (critical.isEmpty) return 100;
    final compliant = critical
        .where((d) => d.status != DocumentStatus.expired)
        .length;
    return ((compliant / critical.length) * 100).round();
  }

  /// Get upcoming actions to surface on dashboard
  List<ActionItem> getUpcomingActions() {
    final actions = <ActionItem>[];

    // Expiring documents → renewal actions
    for (final doc in getExpiringDocuments(days: 60)) {
      final days = doc.expiryDate!.difference(DateTime.now()).inDays;
      final priority =
          days < 0 ? ActionPriority.critical : (days <= 14 ? ActionPriority.critical : ActionPriority.upcoming);
      actions.add(ActionItem(
        id: 'action_renew_${doc.id}',
        title: 'Renew ${doc.title}',
        description: days < 0
            ? 'Expired ${(-days)} days ago. Renew immediately.'
            : 'Expires in $days days. Act before coverage lapses.',
        impact: doc.category == DocumentCategory.insurance
            ? 'Risk: Loss of coverage'
            : 'Risk: Document invalid',
        priority: priority,
        category: ActionCategory.renewal,
        dueDate: doc.expiryDate,
        linkedDocumentId: doc.id,
      ));
    }

    // Missing documents → upload actions
    final missing = getMissingDocuments();
    for (final entry in missing.entries) {
      final member =
          _members.firstWhere((m) => m.id == entry.key, orElse: () => _members.first);
      for (final docName in entry.value) {
        actions.add(ActionItem(
          id: 'action_upload_${entry.key}_$docName',
          title: 'Upload $docName for ${member.name.split(' ').first}',
          description:
              '$docName is missing from ${member.name}\'s profile. Keep your vault complete.',
          impact: 'Benefit: Complete documentation',
          priority: ActionPriority.upcoming,
          category: ActionCategory.upload,
          linkedMemberId: entry.key,
        ));
      }
    }

    // Sort: critical first, then by due date
    actions.sort((a, b) {
      if (a.priority.index != b.priority.index) {
        return a.priority.index.compareTo(b.priority.index);
      }
      return a.daysUntilDue.compareTo(b.daysUntilDue);
    });

    return actions;
  }

  /// Build dynamic family timeline
  List<TimelineEvent> buildTimeline() {
    final events = <TimelineEvent>[];
    final now = DateTime.now();

    // Past: documents added
    for (final doc in _documents) {
      events.add(TimelineEvent(
        id: 'evt_added_${doc.id}',
        title: '${doc.title} added',
        subtitle: doc.holderName,
        date: doc.createdAt,
        type: TimelineEventType.documentAdded,
        linkedDocumentId: doc.id,
        isFuture: false,
      ));
    }

    // Future: document expirations
    for (final doc in _documents) {
      if (doc.expiryDate != null && doc.expiryDate!.isAfter(now)) {
        events.add(TimelineEvent(
          id: 'evt_exp_${doc.id}',
          title: '${doc.title} expires',
          subtitle: doc.holderName,
          date: doc.expiryDate!,
          type: TimelineEventType.documentExpiringSoon,
          linkedDocumentId: doc.id,
          isFuture: true,
        ));
      }
    }

    // Past: already expired
    for (final doc in _documents) {
      if (doc.expiryDate != null && doc.expiryDate!.isBefore(now)) {
        events.add(TimelineEvent(
          id: 'evt_expd_${doc.id}',
          title: '${doc.title} expired',
          subtitle: doc.holderName,
          date: doc.expiryDate!,
          type: TimelineEventType.documentExpired,
          linkedDocumentId: doc.id,
          isFuture: false,
        ));
      }
    }

    events.sort((a, b) => a.date.compareTo(b.date));
    return events;
  }

  /// Passport checklist completion
  Map<String, bool> getPassportChecklist(String memberId) {
    final docs = getDocumentsByPerson(memberId);
    final categories = docs.map((d) => d.category).toSet();
    return {
      'Aadhaar / ID Proof': categories.contains(DocumentCategory.identity),
      'Address Proof': categories.contains(DocumentCategory.bills) ||
          categories.contains(DocumentCategory.property),
      'Birth Certificate / Education Cert':
          categories.contains(DocumentCategory.education),
      'Photo': docs.any((d) => d.title.toLowerCase().contains('photo')),
    };
  }

  /// Smart AI response that reads live data (not hardcoded)
  String generateAiResponse(String query) {
    final q = query.toLowerCase();

    // Expiry queries
    if (q.contains('expir') || q.contains('renew') || q.contains('this month')) {
      final expiring = getExpiringDocuments(days: 30);
      final expired = getExpiredDocuments();
      if (expiring.isEmpty && expired.isEmpty) {
        return '✅ Great news! No documents are expiring in the next 30 days. Your vault is in good shape.';
      }
      final sb = StringBuffer();
      if (expired.isNotEmpty) {
        sb.writeln('❌ **Already expired:**');
        for (final d in expired) {
          sb.writeln('• ${d.title} (${d.holderName}) — expired ${(-d.expiryDate!.difference(DateTime.now()).inDays)} days ago');
        }
        sb.writeln();
      }
      if (expiring.isNotEmpty) {
        sb.writeln('⚠️ **Expiring soon:**');
        for (final d in expiring) {
          final days = d.expiryDate!.difference(DateTime.now()).inDays;
          sb.writeln('• ${d.title} (${d.holderName}) — in $days days');
        }
      }
      sb.writeln('\n💡 Tip: Go to Action Center to take action on these.');
      return sb.toString();
    }

    // Member-specific queries
    for (final member in _members) {
      final firstName = member.name.split(' ').first.toLowerCase();
      final relation = member.relation.displayName.toLowerCase();
      if (q.contains(firstName) || q.contains(relation) ||
          (q.contains('amma') && relation == 'spouse') ||
          (q.contains('mother') && relation == 'parent') ||
          (q.contains('father') && relation == 'parent') ||
          (q.contains('daughter') && relation == 'child') ||
          (q.contains('son') && relation == 'child')) {
        final docs = getDocumentsByPerson(member.id);
        if (docs.isEmpty) {
          return '📋 No documents found for ${member.name}. Upload documents to get started.';
        }
        final sb = StringBuffer();
        sb.writeln('👤 **${member.name}\'s Documents (${docs.length} total):**\n');
        for (final d in docs) {
          final status = d.status == DocumentStatus.safe
              ? '✅'
              : d.status == DocumentStatus.expiringSoon
                  ? '⚠️'
                  : '❌';
          sb.writeln('$status ${d.title}');
          if (d.documentNumber != null) sb.writeln('   #${d.documentNumber}');
          if (d.expiryDate != null) {
            final days = d.expiryDate!.difference(DateTime.now()).inDays;
            sb.writeln(
                '   Expires: ${days > 0 ? "in $days days" : "${(-days)} days ago"}');
          }
          sb.writeln();
        }
        return sb.toString();
      }
    }

    // Missing documents
    if (q.contains('missing') || q.contains('incomplete') || q.contains('need')) {
      final missing = getMissingDocuments();
      if (missing.isEmpty) {
        return '✅ All family members have their essential documents. Your vault looks complete!';
      }
      final sb = StringBuffer();
      sb.writeln('📋 **Missing Documents:**\n');
      for (final entry in missing.entries) {
        final member =
            _members.firstWhere((m) => m.id == entry.key, orElse: () => _members.first);
        sb.writeln('**${member.name}:**');
        for (final doc in entry.value) {
          sb.writeln('  ❌ $doc');
        }
        sb.writeln();
      }
      sb.writeln('💡 Upload missing documents from the + button on the home screen.');
      return sb.toString();
    }

    // Insurance queries
    if (q.contains('insurance')) {
      final insurance = _documents
          .where((d) => d.category == DocumentCategory.insurance)
          .toList();
      if (insurance.isEmpty) {
        return '🛡️ No insurance documents found. Consider uploading your health and vehicle insurance policies.';
      }
      final sb = StringBuffer();
      sb.writeln('🛡️ **Insurance Documents:**\n');
      for (final d in insurance) {
        final status = d.status == DocumentStatus.safe
            ? '✅ Safe'
            : d.status == DocumentStatus.expiringSoon
                ? '⚠️ Expiring Soon'
                : '❌ Expired';
        sb.writeln('**${d.title}** — ${d.holderName}');
        sb.writeln('  Status: $status');
        if (d.documentNumber != null) sb.writeln('  Policy No: ${d.documentNumber}');
        if (d.notes != null) sb.writeln('  ${d.notes}');
        sb.writeln();
      }
      return sb.toString();
    }

    // Passport / requirement queries
    if (q.contains('passport') || q.contains('visa')) {
      final realMembers = _members.where((m) => m.id != 'fm_home').toList();
      final sb = StringBuffer();
      sb.writeln('🛂 **Passport Readiness Check:**\n');
      for (final m in realMembers) {
        final checklist = getPassportChecklist(m.id);
        final ready = checklist.values.where((v) => v).length;
        sb.writeln('**${m.name}** — $ready/${checklist.length} ready');
        checklist.forEach((item, has) {
          sb.writeln('  ${has ? "✅" : "❌"} $item');
        });
        sb.writeln();
      }
      return sb.toString();
    }

    // Summary / overview
    if (q.contains('summar') || q.contains('overview') || q.contains('total')) {
      final sb = StringBuffer();
      sb.writeln('📊 **Family Vault Summary:**\n');
      sb.writeln('📁 Total Documents: ${_documents.length}');
      sb.writeln('👨‍👩‍👧 Family Members: ${_members.where((m) => m.id != "fm_home").length}');
      sb.writeln('🏅 Health Score: ${familyHealthScore()}/100');
      sb.writeln('📋 Completeness: ${familyCompletenessScore()}%');
      sb.writeln('⚖️ Compliance: ${complianceScore()}%');
      sb.writeln();
      sb.writeln('**Status:**');
      sb.writeln('✅ Safe: ${_documents.where((d) => d.status == DocumentStatus.safe).length}');
      sb.writeln('⚠️ Expiring Soon: ${_documents.where((d) => d.status == DocumentStatus.expiringSoon).length}');
      sb.writeln('❌ Expired: ${_documents.where((d) => d.status == DocumentStatus.expired).length}');
      return sb.toString();
    }

    // This month's tasks
    if (q.contains('this month') || q.contains('todo') || q.contains('should i do')) {
      final actions = getUpcomingActions().take(5).toList();
      if (actions.isEmpty) {
        return '✅ Nothing urgent this month! Your vault is in great shape.';
      }
      final sb = StringBuffer();
      sb.writeln('📅 **This Month\'s Priority Actions:**\n');
      for (final a in actions) {
        sb.writeln('${a.priority.emoji} **${a.title}**');
        sb.writeln('   ${a.description}');
        sb.writeln('   Impact: ${a.impact}');
        sb.writeln();
      }
      return sb.toString();
    }

    // Default
    final score = familyHealthScore();
    final expiring = getExpiringDocuments(days: 30).length;
    return '''🤖 Namaste! Here's your family vault at a glance:

🏅 **Family Health Score: $score/100**
📁 Documents: ${_documents.length}
⚠️ Needs attention: $expiring document${expiring == 1 ? "" : "s"} expiring soon

You can ask me:
• "What expires this month?"
• "Show Amma's documents"
• "What documents are missing?"
• "Check passport readiness"
• "Give me an overview"
• "What should I do this month?"''';
  }

  /// Builds a compact text context string to send to Gemini as RAG context.
  /// Includes all documents, family members, expiry info, and scores.
  String buildVaultContextForAI() {
    final sb = StringBuffer();
    sb.writeln('=== FAMILY VAULT CONTEXT ===');
    sb.writeln('Family Members: ${_members.where((m) => m.id != "fm_home").map((m) => "${m.name} (${m.relation.displayName}, age ${m.age ?? "?"})").join(", ")}');
    sb.writeln('Total Documents: ${_documents.length}');
    sb.writeln('Health Score: ${familyHealthScore()}/100');
    sb.writeln('Completeness: ${familyCompletenessScore()}%');
    sb.writeln('Compliance: ${complianceScore()}%');
    sb.writeln();

    // Expired and expiring
    final expired = getExpiredDocuments();
    final expiring = getExpiringDocuments(days: 60);
    if (expired.isNotEmpty) {
      sb.writeln('EXPIRED: ${expired.map((d) => "${d.title} (${d.holderName})").join(", ")}');
    }
    if (expiring.isNotEmpty) {
      sb.writeln('EXPIRING SOON:');
      for (final d in expiring) {
        final days = d.expiryDate!.difference(DateTime.now()).inDays;
        sb.writeln('  - ${d.title} (${d.holderName}) — $days days');
      }
    }

    // Per-member document list
    sb.writeln();
    sb.writeln('=== DOCUMENTS BY MEMBER ===');
    for (final m in _members) {
      final docs = getDocumentsByPerson(m.id);
      if (docs.isEmpty) continue;
      sb.writeln('${m.name}:');
      for (final d in docs) {
        final expStr = d.expiryDate != null
            ? ' | expires ${d.expiryDate!.toIso8601String().substring(0, 10)}'
            : '';
        sb.writeln('  [${d.category.displayName}] ${d.title}${d.documentNumber != null ? " #${d.documentNumber}" : ""}$expStr | ${d.status.displayName}');
        if (d.notes != null) sb.writeln('    Notes: ${d.notes}');
      }
    }

    // Missing
    final missing = getMissingDocuments();
    if (missing.isNotEmpty) {
      sb.writeln();
      sb.writeln('=== MISSING DOCUMENTS ===');
      for (final e in missing.entries) {
        final m = _members.firstWhere((m) => m.id == e.key, orElse: () => _members.first);
        sb.writeln('${m.name}: ${e.value.join(", ")}');
      }
    }

    return sb.toString();
  }
}

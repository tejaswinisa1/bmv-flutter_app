import 'package:flutter_test/flutter_test.dart';
import 'package:bharat_memory_vault/services/intelligence/reminder_engine.dart';
import 'package:bharat_memory_vault/models/document_model.dart';
import 'package:bharat_memory_vault/models/reminder_model.dart';

DocumentModel _doc({
  required String id,
  required String title,
  required DocumentCategory category,
  DateTime? expiryDate,
}) {
  final now = DateTime.now();
  return DocumentModel(
    id: id,
    title: title,
    holderName: 'Test User',
    familyMemberId: 'fm_test',
    category: category,
    status: expiryDate != null
        ? DocumentModel.computeStatus(expiryDate)
        : DocumentStatus.safe,
    expiryDate: expiryDate,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('ReminderEngine.generateFor', () {
    test('returns null when document has no expiry date', () {
      final doc = _doc(
        id: 'doc1',
        title: 'Aadhaar Card',
        category: DocumentCategory.identity,
        expiryDate: null,
      );
      expect(ReminderEngine.generateFor(doc), isNull);
    });

    test('generates reminder for insurance 30 days before expiry', () {
      final expiry = DateTime.now().add(const Duration(days: 60));
      final doc = _doc(
        id: 'doc2',
        title: 'Health Insurance',
        category: DocumentCategory.insurance,
        expiryDate: expiry,
      );
      final reminder = ReminderEngine.generateFor(doc);
      expect(reminder, isNotNull);
      expect(reminder!.priority, ReminderPriority.high);
      // Reminder should be 30 days before expiry
      final expectedDue = expiry.subtract(const Duration(days: 30));
      expect(reminder.dueDate.day, expectedDue.day);
    });

    test('generates reminder for passport 180 days before expiry', () {
      final expiry = DateTime.now().add(const Duration(days: 300));
      final doc = _doc(
        id: 'doc3',
        title: 'Passport',
        category: DocumentCategory.identity,
        expiryDate: expiry,
      );
      final reminder = ReminderEngine.generateFor(doc);
      expect(reminder, isNotNull);
      expect(reminder!.priority, ReminderPriority.high);
      final expectedDue = expiry.subtract(const Duration(days: 180));
      expect(reminder.dueDate.day, expectedDue.day);
    });

    test('returns null when reminder due date is already in the past', () {
      // Expiry date 5 days from now, but 30-day lead time → reminder would be 25 days ago
      final expiry = DateTime.now().add(const Duration(days: 5));
      final doc = _doc(
        id: 'doc4',
        title: 'Health Insurance',
        category: DocumentCategory.insurance,
        expiryDate: expiry,
      );
      final reminder = ReminderEngine.generateFor(doc);
      // Insurance has 30-day lead, so reminder date is in past → should be null
      expect(reminder, isNull);
    });

    test('generates bill reminder 5 days before due', () {
      final expiry = DateTime.now().add(const Duration(days: 20));
      final doc = _doc(
        id: 'doc5',
        title: 'Electricity Bill',
        category: DocumentCategory.bills,
        expiryDate: expiry,
      );
      final reminder = ReminderEngine.generateFor(doc);
      expect(reminder, isNotNull);
      expect(reminder!.priority, ReminderPriority.medium);
    });

    test('reminder title contains renew for insurance', () {
      final expiry = DateTime.now().add(const Duration(days: 60));
      final doc = _doc(
        id: 'doc6',
        title: 'Vehicle Insurance',
        category: DocumentCategory.insurance,
        expiryDate: expiry,
      );
      final reminder = ReminderEngine.generateFor(doc);
      expect(reminder, isNotNull);
      expect(reminder!.title.toLowerCase(), contains('renew'));
    });
  });

  group('ReminderEngine.generateBatch', () {
    test('generates reminders only for docs with future expiry', () {
      final docs = [
        _doc(
            id: 'd1',
            title: 'Passport',
            category: DocumentCategory.identity,
            expiryDate: DateTime.now().add(const Duration(days: 400))),
        _doc(
            id: 'd2',
            title: 'Aadhaar Card',
            category: DocumentCategory.identity,
            expiryDate: null),
        _doc(
            id: 'd3',
            title: 'Electricity Bill',
            category: DocumentCategory.bills,
            expiryDate: DateTime.now().add(const Duration(days: 20))),
      ];
      final reminders = ReminderEngine.generateBatch(docs);
      // Passport (400d, 180d lead → 220d future) + Bill (20d, 5d lead → 15d future)
      expect(reminders.length, 2);
    });
  });
}

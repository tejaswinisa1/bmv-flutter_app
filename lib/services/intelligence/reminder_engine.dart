import '../../models/document_model.dart';
import '../../models/reminder_model.dart';
class ReminderConfig {
  final int daysBeforeExpiry;
  final ReminderPriority priority;
  const ReminderConfig(this.daysBeforeExpiry, this.priority);
}
class ReminderEngine {
  static const Map<String, ReminderConfig> _configs = {
    'Insurance Policy':     ReminderConfig(30,  ReminderPriority.high),
    'Health Insurance':     ReminderConfig(30,  ReminderPriority.high),
    'Life Insurance':       ReminderConfig(30,  ReminderPriority.high),
    'Vehicle Insurance':    ReminderConfig(30,  ReminderPriority.high),
    'Passport':             ReminderConfig(180, ReminderPriority.high),
    'Driving License':      ReminderConfig(90,  ReminderPriority.medium),
    'Voter ID':             ReminderConfig(90,  ReminderPriority.low),
    'Electricity Bill':     ReminderConfig(5,   ReminderPriority.medium),
    'Water Bill':           ReminderConfig(5,   ReminderPriority.medium),
    'Gas Bill':             ReminderConfig(5,   ReminderPriority.medium),
    'Internet/Phone Bill':  ReminderConfig(5,   ReminderPriority.low),
    'Warranty Card':        ReminderConfig(15,  ReminderPriority.low),
    'Rental Agreement':     ReminderConfig(30,  ReminderPriority.medium),
    'Medical Prescription': ReminderConfig(7,   ReminderPriority.high),
    'Bonafide Certificate': ReminderConfig(30,  ReminderPriority.low),
    'School Certificate':   ReminderConfig(30,  ReminderPriority.low),
  };
  static const _defaultConfig = ReminderConfig(14, ReminderPriority.medium);
  static ReminderModel? generateFor(DocumentModel doc) {
    if (doc.expiryDate == null) return null;
    final config = _configs[doc.title] ??
        _configs.entries
            .firstWhere(
              (e) => doc.title.toLowerCase().contains(e.key.toLowerCase()),
              orElse: () => const MapEntry('default', _defaultConfig),
            )
            .value;
    final reminderDate =
        doc.expiryDate!.subtract(Duration(days: config.daysBeforeExpiry));
    if (reminderDate.isBefore(DateTime.now())) return null;
    return ReminderModel(
      id: 'rem_${doc.id}',
      title: _titleFor(doc),
      description: _descriptionFor(doc, config.daysBeforeExpiry),
      dueDate: reminderDate,
      documentId: doc.id,
      documentTitle: doc.title,
      priority: config.priority,
      status: ReminderStatus.upcoming,
      createdAt: DateTime.now(),
    );
  }
  static List<ReminderModel> generateBatch(List<DocumentModel> docs) {
    return docs
        .map(generateFor)
        .whereType<ReminderModel>()
        .toList();
  }
  static String _titleFor(DocumentModel doc) {
    final category = doc.category;
    if (category == DocumentCategory.insurance) return 'Renew ${doc.title}';
    if (category == DocumentCategory.bills) return 'Pay ${doc.title}';
    if (doc.title == 'Passport') return 'Passport Renewal Approaching';
    if (doc.title == 'Driving License') return 'Renew Driving License';
    return '${doc.title} Expiring Soon';
  }
  static String _descriptionFor(DocumentModel doc, int days) {
    final expStr = _daysLabel(
        doc.expiryDate!.difference(DateTime.now()).inDays);
    return '${doc.title} for ${doc.holderName} expires $expStr. '
        'Set a reminder $days days in advance.';
  }
  static String _daysLabel(int days) {
    if (days < 0) return '${(-days)} days ago';
    if (days == 0) return 'today';
    if (days == 1) return 'tomorrow';
    return 'in $days days';
  }
}

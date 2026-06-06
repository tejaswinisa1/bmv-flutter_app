// Privacy settings — per-user AI and document privacy controls

enum DocumentVisibility { privateToMe, sharedWithFamily, emergencyOnly }

class PrivacySettings {
  final String userId;
  final bool allowAiSummaries;
  final bool allowAiAssistant;
  final bool allowOpportunityDetection;
  final bool allowAnalytics;
  final bool sensitiveDocumentBlur;
  final int autoLockMinutes; // 0 = disabled
  final DateTime updatedAt;

  const PrivacySettings({
    required this.userId,
    this.allowAiSummaries       = true,
    this.allowAiAssistant       = true,
    this.allowOpportunityDetection = true,
    this.allowAnalytics         = true,
    this.sensitiveDocumentBlur  = false,
    this.autoLockMinutes        = 5,
    required this.updatedAt,
  });

  PrivacySettings copyWith({
    bool? allowAiSummaries,
    bool? allowAiAssistant,
    bool? allowOpportunityDetection,
    bool? allowAnalytics,
    bool? sensitiveDocumentBlur,
    int?  autoLockMinutes,
  }) =>
      PrivacySettings(
        userId:                    userId,
        allowAiSummaries:          allowAiSummaries          ?? this.allowAiSummaries,
        allowAiAssistant:          allowAiAssistant          ?? this.allowAiAssistant,
        allowOpportunityDetection: allowOpportunityDetection ?? this.allowOpportunityDetection,
        allowAnalytics:            allowAnalytics            ?? this.allowAnalytics,
        sensitiveDocumentBlur:     sensitiveDocumentBlur     ?? this.sensitiveDocumentBlur,
        autoLockMinutes:           autoLockMinutes           ?? this.autoLockMinutes,
        updatedAt:                 DateTime.now(),
      );

  factory PrivacySettings.defaults(String userId) => PrivacySettings(
        userId: userId, updatedAt: DateTime.now());

  Map<String, dynamic> toJson() => {
        'userId':                    userId,
        'allowAiSummaries':          allowAiSummaries,
        'allowAiAssistant':          allowAiAssistant,
        'allowOpportunityDetection': allowOpportunityDetection,
        'allowAnalytics':            allowAnalytics,
        'sensitiveDocumentBlur':     sensitiveDocumentBlur,
        'autoLockMinutes':           autoLockMinutes,
        'updatedAt':                 updatedAt.toIso8601String(),
      };

  factory PrivacySettings.fromJson(Map<String, dynamic> j) => PrivacySettings(
        userId:                    j['userId'] as String,
        allowAiSummaries:          j['allowAiSummaries'] as bool?          ?? true,
        allowAiAssistant:          j['allowAiAssistant'] as bool?          ?? true,
        allowOpportunityDetection: j['allowOpportunityDetection'] as bool? ?? true,
        allowAnalytics:            j['allowAnalytics'] as bool?            ?? true,
        sensitiveDocumentBlur:     j['sensitiveDocumentBlur'] as bool?     ?? false,
        autoLockMinutes:           j['autoLockMinutes'] as int?            ?? 5,
        updatedAt:                 DateTime.parse(j['updatedAt'] as String),
      );
}

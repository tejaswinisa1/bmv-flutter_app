class AppConstants {
  AppConstants._();

  static const String appName    = 'Bharat Memory Vault';
  static const String appTagline = "Your Family's AI Chief of Staff";
  static const String appVersion = '5.0.0';

  // ── Hive boxes ──────────────────────────────────────────────────────────────
  static const String hiveDocuments     = 'bmv_documents';
  static const String hiveFamilyMembers = 'bmv_family_members';
  static const String hiveReminders     = 'bmv_reminders';
  static const String hiveProfile       = 'bmv_profile';
  static const String hiveActionItems   = 'bmv_action_items';
  static const String hiveSettings      = 'bmv_settings';

  // ── Routes ──────────────────────────────────────────────────────────────────
  static const String routeSplash         = '/';
  static const String routeOnboarding     = '/onboarding';
  static const String routeAuth           = '/auth';
  static const String routeFamilySetup    = '/family-setup';
  static const String routeHome           = '/home';
  static const String routeVault          = '/vault';
  static const String routeUpload         = '/upload';
  static const String routeReview         = '/review';
  static const String routeDocDetail      = '/document/:id';
  static const String routeActions        = '/actions';
  static const String routeAssistant      = '/assistant';
  static const String routeReminders      = '/reminders';
  static const String routeEmergency      = '/emergency';
  static const String routeInsights       = '/insights';
  static const String routeTimeline       = '/timeline';
  static const String routeNotifications  = '/notifications';
  static const String routeSettings       = '/settings';

  // V5 new routes
  static const String routePricing        = '/pricing';
  static const String routePrivacy        = '/privacy-center';
  static const String routeReferral       = '/referral';
  static const String routeAdmin          = '/admin';
  static const String routeAuditLog       = '/audit-log';

  // ── Cache TTLs ──────────────────────────────────────────────────────────────
  static const Duration docCacheTtl    = Duration(hours: 1);
  static const Duration memberCacheTtl = Duration(hours: 6);

  // ── File limits ─────────────────────────────────────────────────────────────
  static const int maxFileSizeBytes         = 10 * 1024 * 1024;
  static const List<String> allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png'];
}

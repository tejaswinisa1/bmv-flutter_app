// Analytics Service — abstracted event tracking.
// Currently logs to console only.
// TODO: Replace _send() body with your chosen provider:
//   - Firebase Analytics: FirebaseAnalytics.instance.logEvent(name: event, parameters: props)
//   - Mixpanel:           Mixpanel.instance.track(event, props)
//   - PostHog:            Posthog.capture(eventName: event, properties: props)
// Set ANALYTICS_PROVIDER env var to switch providers.

import '../core/utils/logger.dart';

class AnalyticsEvent {
  static const String signupCompleted      = 'signup_completed';
  static const String familyCreated        = 'family_created';
  static const String documentUploaded     = 'document_uploaded';
  static const String ocrCompleted         = 'ocr_completed';
  static const String reminderCreated      = 'reminder_created';
  static const String aiQuestionAsked      = 'ai_question_asked';
  static const String paywallSeen          = 'paywall_seen';
  static const String subscriptionStarted  = 'subscription_started';
  static const String subscriptionCancelled = 'subscription_cancelled';
  static const String documentDeleted      = 'document_deleted';
  static const String exportGenerated      = 'export_generated';
  static const String referralCodeCopied   = 'referral_code_copied';
  static const String onboardingCompleted  = 'onboarding_completed';
  static const String emergencyModeActivated = 'emergency_mode_activated';
  static const String appLocked           = 'app_locked';
}

class AnalyticsService {
  static final AnalyticsService instance = AnalyticsService._();
  AnalyticsService._();

  String? _userId;

  void identify(String userId, {Map<String, dynamic>? traits}) {
    _userId = userId;
    appLogger.d('Analytics.identify: $userId — $traits');
    // TODO: provider.identify(userId, traits)
  }

  void track(String event, {Map<String, dynamic>? properties}) {
    final props = {
      if (_userId != null) 'user_id': _userId,
      'timestamp': DateTime.now().toIso8601String(),
      ...?properties,
    };
    appLogger.d('Analytics[$event]: $props');
    _send(event, props);
  }

  void screen(String screenName, {Map<String, dynamic>? properties}) {
    track('screen_viewed', properties: {
      'screen': screenName,
      ...?properties,
    });
  }

  void reset() {
    _userId = null;
    appLogger.d('Analytics.reset');
    // TODO: provider.reset()
  }

  void _send(String event, Map<String, dynamic> props) {
    // TODO: Wire to your analytics provider here.
    // Example (Firebase):
    //   await FirebaseAnalytics.instance.logEvent(name: event, parameters: props);
    // Example (Mixpanel):
    //   await Mixpanel.getInstance('your-token').track(event, props);
  }
}

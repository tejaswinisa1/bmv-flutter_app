// Local Notifications Service using flutter_local_notifications
// TODO: Add Firebase Cloud Messaging for push notifications

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../../core/utils/logger.dart';
import '../../models/reminder_model.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // ── Initialize ──────────────────────────────────────────────────────────────
  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(android: android, iOS: ios);

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );
    _initialized = true;
    appLogger.i('Notifications initialized');
  }

  // ── Request permissions ─────────────────────────────────────────────────────
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return true; // iOS permissions handled at init
  }

  // ── Schedule a reminder ─────────────────────────────────────────────────────
  Future<void> scheduleReminder(ReminderModel reminder) async {
    if (!_initialized) await initialize();

    final scheduledDate = tz.TZDateTime.from(reminder.dueDate, tz.local);
    if (scheduledDate.isBefore(DateTime.now())) return;

    final notifId = reminder.id.hashCode.abs() % 100000;
    const android = AndroidNotificationDetails(
      'reminders',
      'Document Reminders',
      channelDescription: 'Alerts for expiring documents and due dates',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(android: android, iOS: ios);

    await _plugin.zonedSchedule(
      notifId,
      reminder.title,
      reminder.description,
      scheduledDate,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: reminder.documentId,
    );
    appLogger.i('Reminder scheduled: ${reminder.title} on ${reminder.dueDate}');
  }

  // ── Show immediate notification ─────────────────────────────────────────────
  Future<void> showNow({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized) await initialize();
    const android = AndroidNotificationDetails(
      'instant',
      'Instant Alerts',
      channelDescription: 'Immediate document vault alerts',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(
        android: android, iOS: DarwinNotificationDetails());
    await _plugin.show(
        DateTime.now().millisecondsSinceEpoch % 100000,
        title,
        body,
        details,
        payload: payload);
  }

  // ── Cancel a reminder ───────────────────────────────────────────────────────
  Future<void> cancelReminder(String reminderId) async {
    final id = reminderId.hashCode.abs() % 100000;
    await _plugin.cancel(id);
  }

  // ── Cancel all ──────────────────────────────────────────────────────────────
  Future<void> cancelAll() async => _plugin.cancelAll();

  // ── Notification tap handler ────────────────────────────────────────────────
  void _onNotificationTap(NotificationResponse response) {
    // TODO: Navigate to the relevant document when tapped
    // Use a global navigator key or event bus
    appLogger.i('Notification tapped: payload=${response.payload}');
  }
}

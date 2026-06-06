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
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return true; 
  }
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
  Future<void> cancelReminder(String reminderId) async {
    final id = reminderId.hashCode.abs() % 100000;
    await _plugin.cancel(id);
  }
  Future<void> cancelAll() async => _plugin.cancelAll();
  void _onNotificationTap(NotificationResponse response) {
    appLogger.i('Notification tapped: payload=${response.payload}');
  }
}

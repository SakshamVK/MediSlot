import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'appointment_reminders';

  Future<void> initialize() async {
    tz.initializeTimeZones();

    final timezoneInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    await _notifications.initialize(settings: settings);
  }

  Future<bool> requestPermission() async {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    final enabled = await android?.areNotificationsEnabled() ?? false;

    if (enabled) return true;

    return await android?.requestNotificationsPermission() ?? false;
  }

  Future<void> scheduleAppointmentReminder({
    required String appointmentId,
    required String doctorName,
    required DateTime appointmentDateTime,
  }) async {
    final notificationId = _notificationId(appointmentId);

    // Remove any previous reminder first. This also handles
    // rescheduling to a time less than two hours away.
    await _notifications.cancel(id: notificationId);

    final reminderTime = appointmentDateTime.subtract(const Duration(hours: 2));

    if (!reminderTime.isAfter(DateTime.now())) return;

    await _notifications.zonedSchedule(
      id: notificationId,
      title: 'Upcoming Doctor Appointment',
      body: 'Your appointment with $doctorName is in 2 hours.',
      scheduledDate: tz.TZDateTime.from(reminderTime, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Appointment Reminders',
          channelDescription: 'Reminders for upcoming appointments',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: appointmentId,
    );
  }

  Future<void> cancelReminder(String appointmentId) async {
    await _notifications.cancel(id: _notificationId(appointmentId));
  }

  Future<void> scheduleTestNotification() async {
    await _notifications.zonedSchedule(
      id: 999999,
      title: 'MediSlot Notifications',
      body: 'Your scheduled notifications are working!',
      scheduledDate: tz.TZDateTime.now(
        tz.local,
      ).add(const Duration(seconds: 5)),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Appointment Reminders',
          channelDescription: 'Reminders for upcoming appointments',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  int _notificationId(String value) {
    var hash = 0x811c9dc5;

    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }

    return hash;
  }
}

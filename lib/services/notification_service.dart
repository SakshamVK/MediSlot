import 'package:flutter/foundation.dart';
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

  /// Monochrome drawable in android/app/src/main/res/drawable.
  /// (A coloured launcher icon renders as a white blob in the status bar.)
  static const String _statusBarIcon = 'ic_stat_medislot';

  static const NotificationDetails _reminderDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      'Appointment Reminders',
      channelDescription: 'Reminders for upcoming appointments',
      importance: Importance.high,
      priority: Priority.high,
      icon: _statusBarIcon,
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// [onNotificationTap] receives the payload (the appointment id) when the
  /// user taps a reminder while the app is running or in the background.
  Future<void> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {
    tz.initializeTimeZones();

    try {
      final timezoneInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));
    } catch (error) {
      // Scheduling uses absolute instants, so reminders still fire at the
      // right moment even if the local zone cannot be resolved.
      debugPrint('Could not resolve local timezone: $error');
    }

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _notifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        onNotificationTap?.call(response.payload);
      },
    );
  }

  Future<bool> requestPermission() async {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (android != null) {
      final enabled = await android.areNotificationsEnabled() ?? false;

      if (enabled) return true;

      return await android.requestNotificationsPermission() ?? false;
    }

    final ios = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();

    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: false,
            sound: true,
          ) ??
          false;
    }

    return false;
  }

  /// Whether the OS currently allows notifications (Android). On other
  /// platforms this assumes enabled, since iOS permission is requested
  /// at booking time.
  Future<bool> areNotificationsEnabled() async {
    try {
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      if (android != null) {
        return await android.areNotificationsEnabled() ?? false;
      }

      return true;
    } catch (_) {
      return false;
    }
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
      notificationDetails: _reminderDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: appointmentId,
    );
  }

  Future<void> cancelReminder(String appointmentId) async {
    await _notifications.cancel(id: _notificationId(appointmentId));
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

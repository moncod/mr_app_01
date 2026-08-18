import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Handles OS-level local notifications (flutter_local_notifications + timezone).
///
/// Responsibilities:
///   • init()               – initialise plugin + Android channel
///   • requestPermissions() – ask the user once for notification permission
///   • scheduleWeeklyReminder() – schedule a recurring Saturday 20:00 reminder
class LocalNotificationService {
  LocalNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _weeklyReminderId = 1001;
  static const String _channelId = 'weekly_reminder_channel';
  static const String _channelName = 'Weekly Reminders';
  static const String _channelDesc =
      'Weekly budget-review reminders to keep your finances on track.';

  // ── Init ──────────────────────────────────────────────────────────────────

  /// Call once from [main()] before [runApp].
  static Future<void> init() async {
    // Initialise timezone database
    tz.initializeTimeZones();

    // ── Android settings ──────────────────────────────────────────────────
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');

    // ── iOS settings ──────────────────────────────────────────────────────
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false, // we request manually via requestPermissions()
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );

    await _plugin.initialize(settings: initSettings);

    // Create the Android notification channel (no-op on iOS)
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDesc,
            importance: Importance.high,
          ),
        );
  }

  // ── Permission request ────────────────────────────────────────────────────

  /// Gracefully prompts the user to allow notifications.
  /// On Android 13+ this triggers the system dialog.
  /// On iOS this triggers the native alert/badge/sound permission dialog.
  static Future<bool> requestPermissions() async {
    // iOS
    final iosGranted = await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    // Android 13+
    final androidGranted = await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    return (iosGranted ?? false) || (androidGranted ?? false);
  }

  // ── Weekly reminder ───────────────────────────────────────────────────────

  /// Schedules a weekly notification every Saturday at 20:00 (device local time).
  ///
  /// Safe to call on every cold start — cancels any existing instance first so
  /// there is never a duplicate.
  static Future<void> scheduleWeeklyReminder() async {
    // Cancel any previously scheduled instance to avoid duplicates
    await _plugin.cancel(id: _weeklyReminderId);

    final tz.TZDateTime scheduledDate = _nextSaturdayAt20();

    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _plugin.zonedSchedule(
      id: _weeklyReminderId,
      title: '📊 Weekly Review Time',
      body: "Don't forget to review your expenses and keep your budget on track!",
      scheduledDate: scheduledDate,
      notificationDetails: notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  /// Returns the next Saturday at 20:00 in the device's local timezone.
  static tz.TZDateTime _nextSaturdayAt20() {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime candidate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      20, // 8 PM
    );

    // Advance day-by-day until we land on a Saturday (DateTime.saturday == 6)
    while (candidate.weekday != DateTime.saturday || candidate.isBefore(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }

    return candidate;
  }
}

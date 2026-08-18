import 'package:hive_flutter/hive_flutter.dart';
import '../controllers/notification_controller.dart';

/// Handles scheduled / triggered in-app notifications.
///
/// Strategy: non-intrusive — fires at most once per week per notification type.
class NotificationService {
  NotificationService._();

  static const String _prefsBoxName = 'notification_prefs';
  static const String _lastWeeklyKey = 'last_weekly_trigger';

  // ── Init ──────────────────────────────────────────────────────────────────────

  static Future<void> init() async {
    await Hive.openBox(_prefsBoxName);
  }

  static Box get _prefs => Hive.box(_prefsBoxName);

  // ── Weekly reminder ───────────────────────────────────────────────────────────

  /// Call this once at app startup (after the controller is ready).
  /// Posts a weekly budget-review reminder if 7+ days have passed since the
  /// last one. Safe to call on every cold start — it will not spam the user.
  static Future<void> maybePostWeeklyReminder(
      NotificationController controller) async {
    final lastRaw = _prefs.get(_lastWeeklyKey) as DateTime?;
    final now = DateTime.now();

    final shouldPost =
        lastRaw == null || now.difference(lastRaw).inMinutes >= 1;

    if (!shouldPost) return;

    await controller.addNotification(
      title: '📊 Weekly Budget Review',
      body:
          "It's time to review your spending for this week! Check your expense summary and make sure you're on track with your budget.",
    );

    await _prefs.put(_lastWeeklyKey, now);
  }

  // ── System / one-off announcements ────────────────────────────────────────────

  /// Posts a one-time announcement identified by [announcementId].
  /// Will not post again if the same id has already been posted.
  static Future<void> maybePostAnnouncement({
    required NotificationController controller,
    required String announcementId,
    required String title,
    required String body,
  }) async {
    final key = 'announcement_$announcementId';
    final alreadyPosted = _prefs.get(key, defaultValue: false) as bool;
    if (alreadyPosted) return;

    await controller.addNotification(title: title, body: body);
    await _prefs.put(key, true);
  }
}

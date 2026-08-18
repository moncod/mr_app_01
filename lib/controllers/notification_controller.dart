import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/notification_model.dart';
import '../services/hive_service.dart';

/// Manages the in-app notification inbox state.
class NotificationController extends ChangeNotifier {
  static const _uuid = Uuid();

  // ── Getters ───────────────────────────────────────────────────────────────────

  /// All notifications, newest first.
  List<NotificationModel> get notifications =>
      HiveService.notificationsBox.values.toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

  /// Number of unread notifications.
  int get unreadCount =>
      HiveService.notificationsBox.values.where((n) => !n.isRead).length;

  // ── Actions ───────────────────────────────────────────────────────────────────

  /// Adds a new notification to the inbox.
  Future<void> addNotification({
    required String title,
    required String body,
  }) async {
    final notification = NotificationModel(
      id: _uuid.v4(),
      title: title,
      body: body,
      timestamp: DateTime.now(),
      isRead: false,
    );
    await HiveService.notificationsBox.put(notification.id, notification);
    notifyListeners();
  }

  /// Marks a single notification as read.
  Future<void> markAsRead(String id) async {
    final notification = HiveService.notificationsBox.get(id);
    if (notification != null && !notification.isRead) {
      notification.isRead = true;
      await notification.save();
      notifyListeners();
    }
  }

  /// Marks all notifications as read.
  Future<void> markAllAsRead() async {
    final box = HiveService.notificationsBox;
    for (final n in box.values) {
      if (!n.isRead) {
        n.isRead = true;
        await n.save();
      }
    }
    notifyListeners();
  }

  /// Deletes a single notification.
  Future<void> deleteNotification(String id) async {
    await HiveService.notificationsBox.delete(id);
    notifyListeners();
  }

  /// Clears all notifications.
  Future<void> clearAll() async {
    await HiveService.notificationsBox.clear();
    notifyListeners();
  }
}

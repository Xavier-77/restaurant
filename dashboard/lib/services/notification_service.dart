import 'dart:async';
import 'package:restaurant_dashboard/models/notification.dart';
import 'package:restaurant_dashboard/services/notification_api_service.dart';

class NotificationService {
  final String restaurantId;
  final _notificationsController = StreamController<List<AppNotification>>.broadcast();
  Timer? _timer;

  NotificationService({this.restaurantId = 'default'}) {
    if (restaurantId != 'default' && restaurantId.isNotEmpty) {
      _startPolling();
    }
  }

  void _startPolling() {
    refresh();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
  }

  void dispose() {
    _timer?.cancel();
    _notificationsController.close();
  }

  Future<void> refresh() async {
    if (restaurantId == 'default' || restaurantId.isEmpty) return;
    try {
      final list = await NotificationApiService.getNotifications(restaurantId);
      final notifications = list.map((m) => AppNotification.fromMap(m['id'].toString(), m)).toList();
      _notificationsController.add(notifications);
    } catch (e) {
      print('Error fetching notifications via API: $e');
    }
  }

  // Get all notifications stream
  Stream<List<AppNotification>> getNotifications() => _notificationsController.stream;

  // Get unread notifications count stream (simplified for now, could also use a controller)
  Stream<int> getUnreadCount() {
    return Stream.periodic(const Duration(seconds: 30)).asyncMap((_) async {
      if (restaurantId == 'default' || restaurantId.isEmpty) return 0;
      try {
        return await NotificationApiService.getUnreadCount(restaurantId);
      } catch (e) {
        print('Error fetching unread count via API: $e');
        return 0;
      }
    });
  }

  // Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await NotificationApiService.markAsRead(restaurantId, notificationId);
      refresh(); // Immediate update
    } catch (e) {
      print('Error marking notification as read: $e');
    }
  }

  // Mark all notifications as read
  Future<void> markAllAsRead() async {
    try {
      await NotificationApiService.markAllAsRead(restaurantId);
      refresh(); // Immediate update
    } catch (e) {
      print('Error marking all notifications as read: $e');
    }
  }

  // Delete a notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await NotificationApiService.deleteNotification(restaurantId, notificationId);
      refresh(); // Immediate update
    } catch (e) {
      print('Error deleting notification: $e');
    }
  }

  // Delete all read notifications
  Future<void> clearReadNotifications() async {
    try {
      await NotificationApiService.clearReadNotifications(restaurantId);
      refresh(); // Immediate update
    } catch (e) {
      print('Error clearing read notifications: $e');
    }
  }
}

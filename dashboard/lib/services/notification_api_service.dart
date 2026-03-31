import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_service.dart';

class NotificationApiService {
  static Future<List<Map<String, dynamic>>> getNotifications(String restaurantId) async {
    final response = await ApiService.get('/restaurants/$restaurantId/notifications');

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
      return data.cast<Map<String, dynamic>>();
    } else {
      throw Exception('Failed to load notifications');
    }
  }

  static Future<void> markAsRead(String restaurantId, String notificationId) async {
    final response = await ApiService.patch('/restaurants/$restaurantId/notifications/$notificationId/read', {});

    if (response.statusCode != 200) {
      throw Exception('Failed to mark notification as read');
    }
  }

  static Future<int> getUnreadCount(String restaurantId) async {
    final response = await ApiService.get('/restaurants/$restaurantId/notifications/unread-count');

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      return data['count'] as int;
    } else {
      throw Exception('Failed to load unread count');
    }
  }

  static Future<void> markAllAsRead(String restaurantId) async {
    final response = await ApiService.patch('/restaurants/$restaurantId/notifications/read-all', {});
    if (response.statusCode != 200) {
      throw Exception('Failed to mark all notifications as read');
    }
  }

  static Future<void> deleteNotification(String restaurantId, String notificationId) async {
    final response = await ApiService.delete('/restaurants/$restaurantId/notifications/$notificationId');
    if (response.statusCode != 200) {
      throw Exception('Failed to delete notification');
    }
  }

  static Future<void> clearReadNotifications(String restaurantId) async {
    final response = await ApiService.delete('/restaurants/$restaurantId/notifications/clear-read');
    if (response.statusCode != 200) {
      throw Exception('Failed to clear read notifications');
    }
  }
}

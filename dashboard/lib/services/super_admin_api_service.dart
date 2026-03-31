import 'dart:convert';
import 'api_service.dart';

class SuperAdminApiService {
  static Future<Map<String, dynamic>> getGlobalStats() async {
    final response = await ApiService.get('/super-admin/stats');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load global stats');
  }

  static Future<void> createRestaurant(Map<String, dynamic> data) async {
    final response = await ApiService.post('/super-admin/restaurants', data);
    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to create restaurant');
    }
  }

  static Future<void> updateSubscription(String restaurantId, int months) async {
    final response = await ApiService.patch(
      '/super-admin/restaurants/$restaurantId/subscription',
      {'months': months},
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update subscription');
    }
  }

  static Future<void> updateStatus(String restaurantId, bool active) async {
    final response = await ApiService.patch(
      '/super-admin/restaurants/$restaurantId/status',
      {'active': active},
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update status');
    }
  }

  static Future<Map<String, dynamic>> getAdminDetails(String restaurantId) async {
    final response = await ApiService.get('/super-admin/restaurants/$restaurantId/admin');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load admin details');
  }
}

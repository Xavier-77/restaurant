import 'dart:convert';
import 'api_service.dart';

class RestaurantApiService {
  static Future<List<Map<String, dynamic>>> getActiveRestaurants() async {
    final response = await ApiService.get('/restaurants');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.cast<Map<String, dynamic>>();
    }
    throw Exception('Failed to load restaurants');
  }

  static Future<Map<String, dynamic>> getRestaurant(String id) async {
    final response = await ApiService.get('/restaurants/$id');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load restaurant');
  }
}

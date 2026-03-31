import 'dart:convert';
import '../models/menu_item.dart';
import 'api_service.dart';

class MenuApiService {
  static Future<List<MenuItem>> getMenuItems(String restaurantId) async {
    final response = await ApiService.get('/restaurants/$restaurantId/menu?onlyAvailable=true');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((item) => MenuItem.fromMap(item['id'], item)).toList();
    }
    throw Exception('Failed to load menu');
  }

  static Future<List<String>> getCategories(String restaurantId) async {
    final response = await ApiService.get('/restaurants/$restaurantId/categories');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.cast<String>();
    }
    throw Exception('Failed to load categories');
  }
}

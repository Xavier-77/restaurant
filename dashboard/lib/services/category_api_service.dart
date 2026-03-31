import 'dart:convert';
import 'api_service.dart';

class CategoryApiService {
  final String restaurantId;

  CategoryApiService({required this.restaurantId});

  Future<List<String>> getCategories() async {
    final response = await ApiService.get('/restaurants/$restaurantId/categories');
    if (response.statusCode == 200) {
      return List<String>.from(jsonDecode(response.body));
    }
    throw Exception('Failed to load categories');
  }

  Future<void> addCategory(String name) async {
    final response = await ApiService.post('/restaurants/$restaurantId/categories', {'name': name});
    if (response.statusCode != 200) {
      throw Exception('Failed to add category');
    }
  }

  Future<void> deleteCategory(String name) async {
    final response = await ApiService.delete('/restaurants/$restaurantId/categories/$name');
    if (response.statusCode != 200) {
      throw Exception('Failed to delete category');
    }
  }
}

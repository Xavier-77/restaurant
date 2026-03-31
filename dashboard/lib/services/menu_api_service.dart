import 'dart:convert';
import 'dart:typed_data';
import '../models/menu_item.dart';
import 'api_service.dart';
import 'package:http/http.dart' as http;

class MenuApiService {
  final String restaurantId;

  MenuApiService({required this.restaurantId});

  Future<List<MenuItem>> getMenuItems() async {
    final response = await ApiService.get('/restaurants/$restaurantId/menu');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((item) => MenuItem.fromMap(item['id'], item)).toList();
    }
    throw Exception('Failed to load menu items');
  }

  Future<void> addMenuItem(MenuItem item) async {
    final response = await ApiService.post('/restaurants/$restaurantId/menu', item.toMap());
    if (response.statusCode != 200) {
      throw Exception('Failed to add menu item');
    }
  }

  Future<void> updateMenuItem(MenuItem item) async {
    final response = await ApiService.put('/restaurants/$restaurantId/menu/${item.id}', item.toMap());
    if (response.statusCode != 200) {
      throw Exception('Failed to update menu item');
    }
  }

  Future<void> deleteMenuItem(String id) async {
    final response = await ApiService.delete('/restaurants/$restaurantId/menu/$id');
    if (response.statusCode != 200) {
      throw Exception('Failed to delete menu item');
    }
  }

  Future<String> uploadImage(Uint8List fileData, String itemId) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiService.baseUrl}/restaurants/$restaurantId/menu/$itemId/image'),
    );
    
    final token = await ApiService.getToken();
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(http.MultipartFile.fromBytes(
      'file',
      fileData,
      filename: 'image.jpg',
    ));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['imageUrl'];
    }
    throw Exception('Failed to upload image');
  }
}

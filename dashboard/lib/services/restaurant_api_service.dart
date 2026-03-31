import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'api_service.dart';

class RestaurantApiService {
  final String restaurantId;

  RestaurantApiService({required this.restaurantId});

  Future<Map<String, dynamic>> getConfig() async {
    final response = await ApiService.get('/restaurants/$restaurantId');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load restaurant config');
  }

  Future<void> updateConfig(Map<String, dynamic> data) async {
    final response = await ApiService.patch('/restaurants/$restaurantId', data);
    if (response.statusCode != 200) {
      throw Exception('Failed to update restaurant config');
    }
  }

  Future<String> uploadImage(Uint8List fileData) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiService.baseUrl}/restaurants/$restaurantId/image'),
    );
    
    final token = await ApiService.getToken();
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(http.MultipartFile.fromBytes(
      'file',
      fileData,
      filename: 'logo.jpg',
    ));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['imageUrl'];
    }
    throw Exception('Failed to upload image');
  }

  Future<List<Map<String, dynamic>>> getAllRestaurants() async {
    final response = await ApiService.get('/restaurants');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.cast<Map<String, dynamic>>();
    }
    throw Exception('Failed to load restaurants');
  }

  Future<void> deleteRestaurant() async {
    final response = await ApiService.delete('/restaurants/$restaurantId');
    if (response.statusCode != 200 && response.statusCode != 404) {
      throw Exception('Failed to delete restaurant');
    }
  }
}

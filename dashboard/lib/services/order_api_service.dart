import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/restaurant_order.dart';
import 'api_service.dart';

class OrderApiService {
  final String restaurantId;

  OrderApiService({required this.restaurantId});

  Future<List<RestaurantOrder>> getOrders() async {
    final response = await ApiService.get('/restaurants/$restaurantId/orders');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      // Note: RestaurantOrder.fromMap handles the parsing
      return data.map((json) => RestaurantOrder.fromMap(json['id'], json)).toList();
    }
    throw Exception('Failed to load orders');
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    final response = await ApiService.patch(
      '/restaurants/$restaurantId/orders/$orderId/status',
      {'status': status},
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update order status');
    }
  }

  Future<String> uploadVoiceNote(String filePath) async {
    final uri = Uri.parse('${ApiService.baseUrl}/restaurants/$restaurantId/orders/voice-note');
    final request = http.MultipartRequest('POST', uri);
    
    final token = await ApiService.getToken();
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    
    if (kIsWeb) {
      // On web, filePath is a blob URL. We need to fetch the bytes.
      final blobResponse = await http.get(Uri.parse(filePath));
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        blobResponse.bodyBytes,
        filename: 'voice.m4a',
      ));
    } else {
      request.files.add(await http.MultipartFile.fromPath('file', filePath));
    }
    
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['url'];
    }
    throw Exception('Failed to upload voice note: ${response.body}');
  }

  Future<void> updateOrderResponse(String orderId, String responseUrl) async {
    final response = await ApiService.patch(
      '/restaurants/$restaurantId/orders/$orderId/response',
      {'url': responseUrl},
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update order response: ${response.body}');
    }
  }
}

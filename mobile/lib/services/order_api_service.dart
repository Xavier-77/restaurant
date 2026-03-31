import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/order.dart'; 
import 'api_service.dart';

class OrderApiService {
  static Future<List<Order>> getOrders(String restaurantId) async {
    final response = await ApiService.get('/restaurants/$restaurantId/orders');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Order.fromMap(json)).toList();
    }
    throw Exception('Failed to load orders');
  }

  static Future<Order> createOrder(String restaurantId, Map<String, dynamic> orderData) async {
    final response = await ApiService.post('/restaurants/$restaurantId/orders', orderData);
    if (response.statusCode == 200) {
      return Order.fromMap(jsonDecode(response.body));
    }
    throw Exception('Failed to create order: ${response.body}');
  }

  static Future<void> updateOrderStatus(String restaurantId, String orderId, String status) async {
    final response = await ApiService.patch('/restaurants/$restaurantId/orders/$orderId/status', {'status': status});
    if (response.statusCode != 200) {
      throw Exception('Failed to update order status: ${response.body}');
    }
  }

  static Future<void> cancelOrder(String restaurantId, String orderId) async {
    final response = await ApiService.post('/restaurants/$restaurantId/orders/$orderId/cancel', {});
    if (response.statusCode != 200) {
      throw Exception('Failed to cancel order: ${response.body}');
    }
  }

  static Future<String> uploadVoiceNote(String restaurantId, String filePath) async {
    final uri = Uri.parse('${ApiService.baseUrl}/restaurants/$restaurantId/orders/voice-note');
    final request = http.MultipartRequest('POST', uri);
    
    final token = await ApiService.getToken();
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    
    request.files.add(await http.MultipartFile.fromPath('file', filePath));
    
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['url'];
    }
    throw Exception('Failed to upload voice note: ${response.body}');
  }
}

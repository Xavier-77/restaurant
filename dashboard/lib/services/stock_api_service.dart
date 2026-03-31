import 'dart:convert';
import 'api_service.dart';

class StockApiService {
  static Future<List<Map<String, dynamic>>> getStock(String restaurantId) async {
    final response = await ApiService.get('/stock?restaurantId=$restaurantId');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.cast<Map<String, dynamic>>();
    }
    throw Exception('Failed to load stock');
  }

  static Future<Map<String, dynamic>> createMaterial(Map<String, dynamic> material) async {
    final response = await ApiService.post('/stock', material);
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to create material');
  }

  static Future<void> addTransaction(String materialId, double quantity, String type, String reason) async {
    final response = await ApiService.post('/stock/$materialId/transaction', {
      'quantity': quantity,
      'type': type,
      'reason': reason,
    });
    if (response.statusCode != 200) {
      throw Exception('Failed to add transaction');
    }
  }

  static Future<List<Map<String, dynamic>>> getHistory(String materialId) async {
    final response = await ApiService.get('/stock/$materialId/history');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.cast<Map<String, dynamic>>();
    }
    throw Exception('Failed to load history');
  }
}

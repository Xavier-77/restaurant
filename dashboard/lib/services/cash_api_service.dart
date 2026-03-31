import 'dart:convert';
import 'api_service.dart';

class CashApiService {
  static Future<Map<String, dynamic>?> getStatus(String restaurantId) async {
    final response = await ApiService.get('/cash/status?restaurantId=$restaurantId');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 204) {
      return null;
    }
    throw Exception('Failed to load cash status');
  }

  static Future<Map<String, dynamic>> openRegister(String restaurantId, double openingBalance) async {
    final response = await ApiService.post('/cash/open?restaurantId=$restaurantId', {
      'openingBalance': openingBalance,
    });
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to open register');
  }

  static Future<Map<String, dynamic>> closeRegister(String restaurantId, double closingBalance) async {
    final response = await ApiService.post('/cash/close?restaurantId=$restaurantId', {
      'closingBalance': closingBalance,
    });
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to close register');
  }

  static Future<void> recordTransaction(String restaurantId, double amount, String type, String description, String category) async {
    final response = await ApiService.post('/cash/transactions?restaurantId=$restaurantId', {
      'amount': amount,
      'type': type,
      'description': description,
      'category': category,
    });
    if (response.statusCode != 200) {
      throw Exception('Failed to record transaction');
    }
  }

  static Future<List<Map<String, dynamic>>> getHistory(String restaurantId) async {
    final response = await ApiService.get('/cash/history?restaurantId=$restaurantId');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.cast<Map<String, dynamic>>();
    }
    throw Exception('Failed to load cash history');
  }

  static Future<List<Map<String, dynamic>>> getTransactions(String registerId) async {
    final response = await ApiService.get('/cash/history/$registerId/transactions');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.cast<Map<String, dynamic>>();
    }
    throw Exception('Failed to load transactions');
  }
}

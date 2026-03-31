import 'dart:convert';
import 'api_service.dart';

class ReferralApiService {
  static Future<Map<String, dynamic>> getStats() async {
    try {
      final response = await ApiService.get('/referral/stats');
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      throw Exception('Failed to load referral stats: ${response.statusCode}');
    } catch (e) {
      print('ReferralApiService Stats Error: $e');
      rethrow;
    }
  }
}

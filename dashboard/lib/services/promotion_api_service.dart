import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/promotion.dart';
import 'api_service.dart';

class PromotionApiService {
  static Future<List<Promotion>> getPromotions(String restaurantId, {bool onlyActive = false}) async {
    final response = await ApiService.get('/restaurants/$restaurantId/promotions?onlyActive=$onlyActive');

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
      return data.map((m) => Promotion.fromMap(m['id'].toString(), m)).toList();
    } else {
      throw Exception('Failed to load promotions');
    }
  }

  static Future<Promotion> createPromotion(String restaurantId, Promotion promotion) async {
    final response = await ApiService.post('/restaurants/$restaurantId/promotions', promotion.toMap());

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = json.decode(utf8.decode(response.bodyBytes));
      return Promotion.fromMap(data['id'].toString(), data);
    } else {
      throw Exception('Failed to create promotion');
    }
  }

  static Future<Promotion> updatePromotion(String restaurantId, String id, Promotion promotion) async {
    final response = await ApiService.put('/restaurants/$restaurantId/promotions/$id', promotion.toMap());

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = json.decode(utf8.decode(response.bodyBytes));
      return Promotion.fromMap(data['id'].toString(), data);
    } else {
      throw Exception('Failed to update promotion');
    }
  }

  static Future<void> deletePromotion(String restaurantId, String id) async {
    final response = await ApiService.delete('/restaurants/$restaurantId/promotions/$id');

    if (response.statusCode != 200) {
      throw Exception('Failed to delete promotion');
    }
  }
}

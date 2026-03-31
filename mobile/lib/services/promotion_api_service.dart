import 'dart:convert';
import '../models/promotion.dart';
import 'api_service.dart';

class PromotionApiService {
  static Future<List<Promotion>> getPromotions(String restaurantId) async {
    final response = await ApiService.get('/restaurants/$restaurantId/promotions?onlyActive=true');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Promotion.fromMap(json['id'], json)).toList();
    }
    throw Exception('Failed to load promotions');
  }
}

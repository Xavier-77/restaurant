import 'dart:convert';
import 'api_service.dart';

class ReviewApiService {
  static Future<void> addReview({
    required String restaurantId,
    required String orderId,
    required double rating,
    required String comment,
    required String userName,
    String? userId,
  }) async {
    final response = await ApiService.post('/restaurants/$restaurantId/reviews', {
      'orderId': orderId,
      'rating': rating,
      'comment': comment,
      'userName': userName,
      'userId': userId,
    });

    if (response.statusCode != 200) {
      throw Exception('Failed to add review: ${response.body}');
    }
  }

  static Future<List<Map<String, dynamic>>> getReviews(String restaurantId) async {
    final response = await ApiService.get('/restaurants/$restaurantId/reviews');
    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    }
    throw Exception('Failed to load reviews');
  }

  static Future<Map<String, dynamic>?> getReviewByOrderId(String restaurantId, String orderId) async {
    try {
      final response = await ApiService.get('/restaurants/$restaurantId/reviews/order/$orderId');
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}

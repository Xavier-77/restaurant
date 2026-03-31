import 'dart:convert';
import 'api_service.dart';

class ReviewApiService {
  final String restaurantId;

  ReviewApiService({required this.restaurantId});

  Future<List<Map<String, dynamic>>> getReviews() async {
    final response = await ApiService.get('/restaurants/$restaurantId/reviews');
    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body).map((item) {
        // Ensure id is present for UI mapping
        return item as Map<String, dynamic>;
      }));
    }
    throw Exception('Failed to load reviews');
  }

  Future<void> addReviewResponse(String reviewId, String responseText) async {
    final response = await ApiService.patch(
      '/restaurants/$restaurantId/reviews/$reviewId/response',
      {'response': responseText},
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to add review response: ${response.statusCode} - ${response.body}');
    }
  }
}

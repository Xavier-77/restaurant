import 'review_api_service.dart';

class ReviewService {
  Future<void> addReview({
    required String restaurantId,
    required String orderId,
    required double rating,
    required String comment,
    required String userName,
    String? userId,
  }) async {
    print('📝 Adding review to Backend...');
    await ReviewApiService.addReview(
      restaurantId: restaurantId,
      orderId: orderId,
      rating: rating,
      comment: comment,
      userName: userName,
      userId: userId,
    );
    print('✅ Review added.');
  }
}

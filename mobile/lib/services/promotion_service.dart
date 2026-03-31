import 'package:restaurant_mobile/services/promotion_api_service.dart';

class PromotionService {
  static Future<bool> hasActivePromotions(String restaurantId) async {
    try {
      final now = DateTime.now();
      final promotions = await PromotionApiService.getPromotions(restaurantId);
      
      return promotions.any((p) => 
        p.isActive && 
        p.startDate.isBefore(now) && 
        p.endDate.isAfter(now)
      );
    } catch (e) {
      return false;
    }
  }
}

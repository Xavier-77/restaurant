import 'dart:async';
import '../models/promotion.dart';
import 'promotion_api_service.dart';

class PromotionService {
  final String restaurantId;
  final _promotionsController = StreamController<List<Promotion>>.broadcast();
  Timer? _timer;

  PromotionService({this.restaurantId = 'default'}) {
    if (restaurantId != 'default' && restaurantId.isNotEmpty) {
      _startPolling();
    }
  }

  void _startPolling() {
    refresh();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
  }

  void dispose() {
    _timer?.cancel();
    _promotionsController.close();
  }

  Future<void> refresh() async {
    if (restaurantId == 'default' || restaurantId.isEmpty) return;
    try {
      final list = await PromotionApiService.getPromotions(restaurantId);
      _promotionsController.add(list);
    } catch (e) {
      print('Error fetching promotions via API: $e');
    }
  }

  Stream<List<Promotion>> getPromotions() => _promotionsController.stream;

  Future<void> createPromotion(Promotion promotion) async {
    await PromotionApiService.createPromotion(restaurantId, promotion);
    refresh();
  }

  Future<void> updatePromotion(String id, Promotion promotion) async {
    await PromotionApiService.updatePromotion(restaurantId, id, promotion);
    refresh();
  }

  Future<void> deletePromotion(String id) async {
    await PromotionApiService.deletePromotion(restaurantId, id);
    refresh();
  }
}

import 'package:flutter/material.dart';
import 'package:restaurant_mobile/models/menu_item.dart';
import 'package:restaurant_mobile/models/order.dart';
import 'package:restaurant_mobile/models/customization_option.dart';
import 'package:restaurant_mobile/models/promotion.dart';
import 'package:restaurant_mobile/services/promotion_api_service.dart';
import 'package:restaurant_mobile/services/api_service.dart';
import 'dart:convert';

class CartProvider extends ChangeNotifier {
  final Map<String, CartItem> _items = {};
  List<Promotion> _activePromotions = [];
  double _discountAmount = 0.0;

  List<Promotion> get activePromotions => _activePromotions;
  double get discountAmount => _discountAmount;

  Map<String, CartItem> get items => {..._items};

  int get itemCount => _items.length;

  double get subtotal {
    double total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.total;
    });
    return total;
  }

  double get totalAmount => subtotal - _discountAmount;

  void _recalculateDiscount() {
    _discountAmount = 0.0;
    if (_activePromotions.isEmpty || _items.isEmpty) return;

    final currentSubtotal = subtotal;
    double bestDiscount = 0.0;

    for (final promo in _activePromotions) {
      if (currentSubtotal < promo.minOrderAmount) continue;

      double currentPromoDiscount = 0.0;
      
      if (promo.targetItems.isEmpty) {
        // Global discount
        if (promo.discountType == 'percentage') {
          currentPromoDiscount = currentSubtotal * (promo.discountValue / 100);
        } else {
          currentPromoDiscount = promo.discountValue;
        }
      } else {
        // Item-specific discount
         double eligibleItemsTotal = 0.0;
         _items.forEach((key, cartItem) {
           if (promo.targetItems.contains(cartItem.item.id)) {
             eligibleItemsTotal += cartItem.total;
           }
         });
         
         if (promo.discountType == 'percentage') {
           currentPromoDiscount = eligibleItemsTotal * (promo.discountValue / 100);
         } else {
            if (eligibleItemsTotal > 0) {
               currentPromoDiscount = promo.discountValue;
            }
         }
      }
      
      if (currentPromoDiscount > bestDiscount) {
        bestDiscount = currentPromoDiscount;
      }
    }
    
    // Ensure discount doesn't exceed subtotal
    _discountAmount = bestDiscount > currentSubtotal ? currentSubtotal : bestDiscount;
  }

  String _generateCartKey(String itemId, List<CustomizationOption> options) {
    if (options.isEmpty) return itemId;
    // Sort options by name to ensure consistent key generation regardless of selection order
    final sortedOptions = List<CustomizationOption>.from(options)
      ..sort((a, b) => a.name.compareTo(b.name));
    final optionsString = sortedOptions.map((o) => '${o.name}-${o.price}').join('|');
    return '$itemId|$optionsString';
  }

  void addItem(MenuItem item, {List<CustomizationOption> options = const []}) {
    final key = _generateCartKey(item.id, options);
    
    if (_items.containsKey(key)) {
      _items.update(
        key,
        (existing) => CartItem(
          item: existing.item, 
          quantity: existing.quantity + 1,
          selectedOptions: existing.selectedOptions,
        ),
      );
    } else {
      _items.putIfAbsent(key, () => CartItem(
        item: item, 
        selectedOptions: options,
      ));
    }
    _recalculateDiscount();
    notifyListeners();
  }

  void removeItem(String itemId) {
    _items.remove(itemId);
    _recalculateDiscount();
    notifyListeners();
  }

  void decrementQuantity(String itemId) {
    if (!_items.containsKey(itemId)) return;
    if (_items[itemId]!.quantity > 1) {
      _items.update(
        itemId,
        (existing) => CartItem(
          item: existing.item, 
          quantity: existing.quantity - 1,
          selectedOptions: existing.selectedOptions,
        ),
      );
    } else {
      _items.remove(itemId);
    }
    _recalculateDiscount();
    notifyListeners();
  }

  void clear() {
    _items.clear();
    _discountAmount = 0.0;
    notifyListeners();
  }

  Future<void> fetchPromotions(String restaurantId, {DateTime? userBirthDate, bool useSpring = true}) async {
    try {
      _activePromotions = await PromotionApiService.getPromotions(restaurantId);
      
      final now = DateTime.now();
      _activePromotions = _activePromotions.where((p) {
        // Additional birthday check if needed (backend might already filter)
        if (p.isBirthdayPromo) {
          if (userBirthDate == null) return false;
          if (userBirthDate.day != now.day || userBirthDate.month != now.month) {
            return false;
          }
        }
        return true;
      }).toList();

      _recalculateDiscount();
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching promotions: $e');
    }
  }

  // Check if restaurant is active/open before checkout
  Future<bool> validateRestaurantStatus(String restaurantId, {bool useSpring = true}) async {
    try {
      final response = await ApiService.get('/restaurants/$restaurantId');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return (data['isActive'] ?? true) && (data['isOpen'] ?? true);
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}

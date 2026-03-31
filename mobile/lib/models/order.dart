import 'package:restaurant_mobile/models/menu_item.dart';
import 'package:restaurant_mobile/models/customization_option.dart';

class CartItem {
  final MenuItem item;
  int quantity;
  final List<CustomizationOption> selectedOptions;

  CartItem({
    required this.item,
    this.quantity = 1,
    this.selectedOptions = const [],
  });

  double get total {
    double optionsTotal = selectedOptions.fold(0, (sum, opt) => sum + opt.price);
    return (item.price + optionsTotal) * quantity;
  }

  static CartItem fromMap(Map<String, dynamic> map) {
    return CartItem(
      item: MenuItem.fromMap(map['itemId'] ?? '', map),
      quantity: map['quantity'] ?? 1,
      selectedOptions: (map['options'] as List? ?? [])
          .map((o) => CustomizationOption(name: o['name'], price: (o['price'] as num).toDouble()))
          .toList(),
    );
  }
}

class Order {
  final String id;
  final String userId;
  final List<CartItem> items;
  final double totalAmount;
  final double discountTotal;
  final String status;
  final String paymentStatus;
  final String type; // dine_in, takeaway
  final String? arrivalTime; // Estimated arrival time
  final String? paymentNumber; // Phone number used for payment
  final String? customerName;
  final String? customerPhone;
  final DateTime createdAt;
  final String? voiceNoteUrl;
  final String? responseVoiceNoteUrl;
  final String? location;
  final String? restaurantId;

  Order({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalAmount,
    this.discountTotal = 0.0,
    required this.status,
    this.paymentStatus = 'pending',
    required this.type,
    this.arrivalTime,
    this.location,
    this.paymentNumber,
    this.customerName,
    this.customerPhone,
    required this.createdAt,
    this.voiceNoteUrl,
    this.responseVoiceNoteUrl,
    this.restaurantId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'items': items.map((i) => {
        'itemId': i.item.id,
        'name': i.item.name,
        'quantity': i.quantity,
        'price': i.item.price,
        'options': i.selectedOptions.map((o) => {'name': o.name, 'price': o.price}).toList(),
      }).toList(),
      'totalAmount': totalAmount,
      'discountTotal': discountTotal,
      'orderStatus': status,
      'orderType': type,
      'paymentStatus': paymentStatus, 
      'arrivalTime': arrivalTime,
      'location': location,
      'paymentNumber': paymentNumber,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'createdAt': createdAt.toIso8601String(),
      'restaurantId': restaurantId,
      'voiceNoteUrl': voiceNoteUrl,
      'responseVoiceNoteUrl': responseVoiceNoteUrl,
    };
  }

  Map<String, dynamic> toSpringMap() {
    return {
      'items': items.map((i) => {
        'menuItemId': i.item.id,
        'name': i.item.name,
        'quantity': i.quantity,
        'price': i.item.price,
      }).toList(),
      'totalAmount': totalAmount,
      'orderType': type,
      'location': location,
      'arrivalTime': arrivalTime,
      'paymentNumber': paymentNumber,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'voiceNoteUrl': voiceNoteUrl,
      'responseVoiceNoteUrl': responseVoiceNoteUrl,
      'paymentStatus': paymentStatus,
    };
  }

  static Order fromMap(Map<String, dynamic> map) {
    return Order(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      items: (map['items'] as List? ?? []).map((i) => CartItem.fromMap(i)).toList(),
      totalAmount: (map['totalAmount'] as num).toDouble(),
      discountTotal: (map['discountTotal'] as num? ?? 0.0).toDouble(),
      status: map['orderStatus'] ?? map['status'] ?? 'pending',
      paymentStatus: map['paymentStatus'] ?? 'pending',
      type: map['orderType'] ?? map['type'] ?? 'dine_in',
      arrivalTime: map['arrivalTime'],
      location: map['location'],
      paymentNumber: map['paymentNumber'],
      customerName: map['customerName'],
      customerPhone: map['customerPhone'],
      createdAt: map['createdAt'] != null 
          ? DateTime.parse(map['createdAt']) 
          : DateTime.now(),
      voiceNoteUrl: map['voiceNoteUrl'],
      responseVoiceNoteUrl: map['responseVoiceNoteUrl'],
      restaurantId: map['restaurantId'],
    );
  }
}

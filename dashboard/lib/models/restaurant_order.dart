class OrderItem {
  final String itemId;
  final String name;
  final int quantity;
  final double price;

  OrderItem({
    required this.itemId,
    required this.name,
    required this.quantity,
    required this.price,
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      itemId: map['itemId'] ?? '',
      name: map['name'] ?? '',
      quantity: map['quantity'] ?? 0,
      price: (map['price'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'itemId': itemId,
      'name': name,
      'quantity': quantity,
      'price': price,
    };
  }
}

class RestaurantOrder {
  final String id;
  final String userId;
  final List<OrderItem> items;
  final double totalAmount;
  final String status;
  final String paymentStatus;
  final String type;
  final String? arrivalTime;
  final String? location;
  final String? paymentNumber;
  final String? customerName;
  final String? customerPhone;
  final DateTime createdAt;
  final bool isCashRecorded;
  final String? voiceNoteUrl;
  final String? responseVoiceNoteUrl;

  RestaurantOrder({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.paymentStatus,
    required this.type,
    this.arrivalTime,
    this.location,
    this.paymentNumber,
    this.customerName,
    this.customerPhone,
    required this.createdAt,
    this.isCashRecorded = false,
    this.voiceNoteUrl,
    this.responseVoiceNoteUrl,
  });

  factory RestaurantOrder.fromMap(String id, Map<String, dynamic> map) {
    DateTime parseDate(dynamic date) {
      if (date == null) return DateTime.now();
      if (date is String) return DateTime.parse(date);
      if (date is DateTime) return date;
      if (date is Map && date.containsKey('_seconds')) {
        return DateTime.fromMillisecondsSinceEpoch(date['_seconds'] * 1000);
      }
      return DateTime.now();
    }

    return RestaurantOrder(
      id: id,
      userId: map['userId'] ?? '',
      items: (map['items'] as List<dynamic>? ?? [])
          .map((i) => OrderItem.fromMap(i as Map<String, dynamic>))
          .toList(),
      totalAmount: (map['totalAmount'] ?? 0).toDouble(),
      status: map['orderStatus'] ?? map['status'] ?? 'pending',
      paymentStatus: map['paymentStatus'] ?? 'pending',
      type: map['orderType'] ?? map['type'] ?? 'dine_in',
      arrivalTime: map['arrivalTime'],
      location: map['location'],
      paymentNumber: map['paymentNumber'],
      customerName: map['customerName'],
      customerPhone: map['customerPhone'],
      createdAt: parseDate(map['createdAt']),
      isCashRecorded: map['isCashRecorded'] ?? map['cashRecorded'] ?? false,
      voiceNoteUrl: map['voiceNoteUrl'],
      responseVoiceNoteUrl: map['responseVoiceNoteUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'items': items.map((i) => i.toMap()).toList(),
      'totalAmount': totalAmount,
      'orderStatus': status,
      'paymentStatus': paymentStatus,
      'orderType': type,
      'arrivalTime': arrivalTime,
      'location': location,
      'paymentNumber': paymentNumber,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'createdAt': createdAt.toIso8601String(),
      'isCashRecorded': isCashRecorded,
      'voiceNoteUrl': voiceNoteUrl,
      'responseVoiceNoteUrl': responseVoiceNoteUrl,
    };
  }
}

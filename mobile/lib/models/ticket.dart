import 'dart:convert';

class Ticket {
  final String id;
  final String orderId;
  final String restaurantId;
  final String? userId;
  final String status;
  final String ticketNumber;
  final double totalAmount;
  final DateTime? locationExpiry;
  final DateTime generatedAt;

  Ticket({
    required this.id,
    required this.orderId,
    required this.restaurantId,
    this.userId,
    required this.status,
    required this.ticketNumber,
    required this.totalAmount,
    this.locationExpiry,
    required this.generatedAt,
  });

  factory Ticket.fromMap(Map<String, dynamic> map) {
    return Ticket(
      id: map['id'] ?? '',
      orderId: map['orderId'] ?? '',
      restaurantId: map['restaurantId'] ?? '',
      userId: map['userId'],
      status: map['status'] ?? 'active',
      ticketNumber: map['ticketNumber'] ?? '',
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0.0,
      locationExpiry: map['locationExpiry'] != null ? DateTime.parse(map['locationExpiry']) : null,
      generatedAt: map['generatedAt'] != null ? DateTime.parse(map['generatedAt']) : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'orderId': orderId,
      'restaurantId': restaurantId,
      'userId': userId,
      'status': status,
      'ticketNumber': ticketNumber,
      'totalAmount': totalAmount,
      'locationExpiry': locationExpiry?.toIso8601String(),
      'generatedAt': generatedAt.toIso8601String(),
    };
  }
}

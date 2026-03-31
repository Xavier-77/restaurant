class Promotion {
  final String id;
  final String title;
  final String description; // Added
  final double discountValue; // e.g., 20.0 for 20%
  final String discountType; // 'percentage' or 'fixed'
  final double minOrderAmount;
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;
  final bool isBirthdayPromo;
  final List<String> targetItems; // Item IDs. Empty means global.

  Promotion({
    required this.id,
    required this.title,
    this.description = '', // Added
    required this.discountValue,
    this.discountType = 'percentage',
    this.minOrderAmount = 0,
    required this.startDate,
    required this.endDate,
    this.isActive = true,
    this.isBirthdayPromo = false,
    this.targetItems = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description, // Added
      'discountValue': discountValue,
      'discountType': discountType,
      'minOrderAmount': minOrderAmount,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'isActive': isActive,
      'isBirthdayPromo': isBirthdayPromo,
      'targetItems': targetItems,
    };
  }

  factory Promotion.fromMap(String id, Map<String, dynamic> map) {
    return Promotion(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '', // Added
      discountValue: (map['discountValue'] ?? 0).toDouble(),
      discountType: map['discountType'] ?? 'percentage',
      minOrderAmount: (map['minOrderAmount'] ?? 0).toDouble(),
      startDate: _parseDate(map['startDate']),
      endDate: _parseDate(map['endDate']),
      isActive: map['isActive'] ?? true,
      isBirthdayPromo: map['isBirthdayPromo'] ?? false,
      targetItems: List<String>.from(map['targetItems'] ?? []),
    );
  }

  static DateTime _parseDate(dynamic date) {
    if (date == null) return DateTime.now();
    if (date is DateTime) return date;
    // Handle Firebase Timestamp
    try {
      if (date is dynamic && date.runtimeType.toString() == 'Timestamp') {
        return date.toDate();
      }
    } catch (_) {}
    // Handle ISO String from API
    if (date is String) return DateTime.parse(date);
    return DateTime.now();
  }
}

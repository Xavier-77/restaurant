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

  factory Promotion.fromMap(String id, Map<String, dynamic> map) {
    return Promotion(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '', // Added
      discountValue: (map['discountValue'] ?? 0).toDouble(),
      discountType: map['discountType'] ?? 'percentage',
      minOrderAmount: (map['minOrderAmount'] ?? 0).toDouble(),
      startDate: DateTime.parse(map['startDate']),
      endDate: DateTime.parse(map['endDate']),
      isActive: map['isActive'] ?? true,
      isBirthdayPromo: map['isBirthdayPromo'] ?? false,
      targetItems: List<String>.from(map['targetItems'] ?? []),
    );
  }
}

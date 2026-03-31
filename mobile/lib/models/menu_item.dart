import 'package:restaurant_mobile/models/customization_option.dart';

class MenuItem {
  final String id;
  final String name;
  final String description;
  final double price;
  final String category;
  final String imageUrl;
  final bool available;
  final int stockQuantity;
  final int lowStockThreshold;
  final bool trackStock;
  final List<CustomizationOption> customizationOptions;

  MenuItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.imageUrl,
    this.available = true,
    this.stockQuantity = 0,
    this.lowStockThreshold = 5,
    this.trackStock = false,
    this.customizationOptions = const [],
  });

  factory MenuItem.fromMap(String id, Map<String, dynamic> map) {
    return MenuItem(
      id: id,
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      category: map['category'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      available: map['available'] ?? true,
      stockQuantity: map['stockQuantity'] ?? 0,
      lowStockThreshold: map['lowStockThreshold'] ?? 5,
      trackStock: map['trackStock'] ?? false,
      customizationOptions: (map['customizationOptions'] as List<dynamic>?)
              ?.map((o) => CustomizationOption(
                    name: o['name'] ?? '',
                    price: (o['price'] ?? 0).toDouble(),
                  ))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'category': category,
      'imageUrl': imageUrl,
      'available': available,
      'stockQuantity': stockQuantity,
      'lowStockThreshold': lowStockThreshold,
      'trackStock': trackStock,
      'customizationOptions': customizationOptions
          .map((o) => {'name': o.name, 'price': o.price})
          .toList(),
    };
  }
}

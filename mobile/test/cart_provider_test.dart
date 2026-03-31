import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_mobile/models/menu_item.dart';
import 'package:restaurant_mobile/providers/cart_provider.dart';

void main() {
  group('CartProvider Tests', () {
    test('Initial cart should be empty', () {
      final cart = CartProvider();
      expect(cart.itemCount, 0);
      expect(cart.totalAmount, 0.0);
    });

    test('Adding an item should update count and total', () {
      final cart = CartProvider();
      final item = MenuItem(
        id: '1',
        name: 'Pizza',
        description: 'Delicious',
        price: 5000,
        category: 'main',
        imageUrl: '',
      );

      cart.addItem(item);

      expect(cart.itemCount, 1);
      expect(cart.totalAmount, 5000.0);
    });

    test('Incrementing quantity should work', () {
      final cart = CartProvider();
      final item = MenuItem(id: '1', name: 'Pizza', description: '', price: 5000, category: '', imageUrl: '');

      cart.addItem(item);
      cart.addItem(item);

      expect(cart.items['1']!.quantity, 2);
      expect(cart.totalAmount, 10000.0);
    });

    test('Decrementing quantity should remove item if quantity reaches 0', () {
      final cart = CartProvider();
      final item = MenuItem(id: '1', name: 'Pizza', description: '', price: 5000, category: '', imageUrl: '');

      cart.addItem(item);
      cart.decrementQuantity('1');

      expect(cart.itemCount, 0);
    });

    test('Clear should remove all items', () {
      final cart = CartProvider();
      final item = MenuItem(id: '1', name: 'Pizza', description: '', price: 5000, category: '', imageUrl: '');

      cart.addItem(item);
      cart.clear();

      expect(cart.itemCount, 0);
    });
  });
}

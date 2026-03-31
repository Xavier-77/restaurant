import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/providers/cart_provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';

import 'package:restaurant_mobile/screens/cart_screen.dart';
import 'package:restaurant_mobile/screens/menu_screen.dart';
import 'package:restaurant_mobile/screens/orders_screen.dart';
import 'package:restaurant_mobile/screens/tickets_screen.dart';
import 'package:restaurant_mobile/screens/profile_screen.dart';
import 'package:restaurant_mobile/services/api_service.dart';
import 'package:restaurant_mobile/screens/debug_config_screen.dart'; // Admin Debug
import 'package:restaurant_mobile/widgets/app_drawer.dart';
import 'package:restaurant_mobile/widgets/promotion_banner.dart'; // Added for dialog

import 'package:restaurant_mobile/services/notification_service.dart';

import 'package:restaurant_mobile/theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const MenuScreen(),
    const OrdersScreen(),
    const TicketsScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      
      // Ensure promotions and restaurant config are fetched here as well
      if (auth.restaurantId != null) {
        final config = context.read<AppConfigProvider>();
        config.loadRestaurant(auth.restaurantId!);
        context.read<CartProvider>().fetchPromotions(auth.restaurantId!, userBirthDate: auth.birthDate);
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfigProvider>();
    final auth = context.watch<AuthProvider>();
    final restaurantId = auth.restaurantId;

    // Use addPostFrameCallback to safely fetch if cart is empty and ID is available
    if (restaurantId != null && context.read<CartProvider>().activePromotions.isEmpty) {
       WidgetsBinding.instance.addPostFrameCallback((_) {
         final birthDate = context.read<AuthProvider>().birthDate;
         context.read<CartProvider>().fetchPromotions(restaurantId, userBirthDate: birthDate, useSpring: config.useSpringBackend);
       });
    }

    if (restaurantId == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: AppTheme.primaryColor),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: _selectedIndex == 0
            ? _buildRestaurantTitle(config.restaurantName, config.logoUrl)
            : Text(
                [config.translate('recent_orders'), config.translate('local_activity'), config.translate('profile')][_selectedIndex - 1],
                style: const TextStyle(color: AppTheme.darkTextColor, fontWeight: FontWeight.bold),
              ),
        centerTitle: true,
        actions: [
          if (_selectedIndex == 0)
            Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_bag_outlined, color: AppTheme.primaryColor),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CartScreen()),
                  ),
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Consumer<CartProvider>(
                    builder: (context, cart, _) => cart.itemCount == 0
                        ? const SizedBox.shrink()
                        : Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                            constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                            child: Text('${cart.itemCount}', style: const TextStyle(color: Colors.white, fontSize: 10), textAlign: TextAlign.center),
                          ),
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          // Status banner (Closed/Inactive)
          _buildStatusBanner(isOpen: config.isRestaurantOpen, isActive: true),
          
          // Re-added Promotion Banner at top of body per user request
          Consumer<CartProvider>(
            builder: (context, cart, _) {
              if (cart.activePromotions.isEmpty) return const SizedBox.shrink();
              return Column(
                children: cart.activePromotions
                    .map((p) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                          child: PromotionBanner(promotion: p),
                        ))
                    .toList(),
              );
            },
          ),

          Expanded(child: _pages[_selectedIndex]),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppTheme.primaryColor,
        unselectedItemColor: Colors.grey,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Accueil'),
          BottomNavigationBarItem(icon: Icon(Icons.favorite_outline), activeIcon: Icon(Icons.favorite), label: 'Favoris'),
          BottomNavigationBarItem(icon: Icon(Icons.local_activity_outlined), activeIcon: Icon(Icons.local_activity), label: 'Tickets'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
  Widget _buildRestaurantTitle(String name, String? logoUrl) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (logoUrl != null)
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(ApiService.buildImageUrl(logoUrl), height: 32, width: 32, fit: BoxFit.cover),
            ),
          ),
        Flexible(
          child: Text(
            name,
            style: const TextStyle(color: AppTheme.darkTextColor, fontWeight: FontWeight.bold),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        _buildPromoBadge(),
      ],
    );
  }

  Widget _buildSpringTitle(AppConfigProvider config) {
    return _buildRestaurantTitle(config.restaurantName, config.logoUrl);
  }

  Widget _buildPromoBadge() {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        if (cart.activePromotions.isEmpty) return const SizedBox.shrink();
        return GestureDetector(
          onTap: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                contentPadding: const EdgeInsets.all(16),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: cart.activePromotions.map((p) => PromotionBanner(promotion: p)).toList(),
                ),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(left: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_offer, color: Colors.white, size: 12),
                const SizedBox(width: 4),
                Text(
                  '-${cart.activePromotions.first.discountValue.toInt()}%',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBanner({required bool isOpen, required bool isActive}) {
    if (!isActive) {
      return Container(
        width: double.infinity,
        color: Colors.grey.shade900,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.block, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Restaurant Désactivé - Veuillez contacter le support',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    if (isOpen) return const SizedBox();

    return Container(
      width: double.infinity,
      color: Colors.red.shade700,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_clock, color: Colors.white, size: 20),
          SizedBox(width: 8),
          const Text(
            'Restaurant Fermé - Commandes suspendues',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

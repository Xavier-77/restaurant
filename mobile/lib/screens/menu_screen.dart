import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/models/menu_item.dart';
import 'package:restaurant_mobile/providers/cart_provider.dart';
import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:restaurant_mobile/models/promotion.dart';
import 'package:restaurant_mobile/services/promotion_api_service.dart';

import 'package:restaurant_mobile/widgets/customization_bottom_sheet.dart';
import 'package:restaurant_mobile/widgets/promotion_banner.dart';
import 'package:restaurant_mobile/services/api_service.dart';
import 'package:restaurant_mobile/services/menu_api_service.dart';
import 'package:restaurant_mobile/theme.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  List<String> _categories = ['Tous'];
  int _activeCategoryIndex = 0;
  bool _isLoadingMenu = false;
  List<MenuItem> _menuItems = [];
  List<Promotion> _promotions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.restaurantId != null) {
        _fetchMenuData(auth.restaurantId!);
        context.read<CartProvider>().fetchPromotions(auth.restaurantId!);
      }
    });
  }

  Future<void> _fetchMenuData(String restaurantId) async {
    setState(() => _isLoadingMenu = true);
    try {
      final cats = await MenuApiService.getCategories(restaurantId);
      final menuItems = await MenuApiService.getMenuItems(restaurantId);
      final promotions = await PromotionApiService.getPromotions(restaurantId);
      //final results = await Future.wait([
      //  MenuApiService.getMenuItems(restaurantId),
      //  PromotionApiService.getPromotions(restaurantId),
      //]);
      setState(() {
        _categories = ['Tous', ...cats];
        //_menuItems = results[0] as List<MenuItem>; // Cast to MenuItem list
        _menuItems = menuItems;
        //_promotions = results[1];
        _promotions = promotions;
        _isLoadingMenu = false;
        _isLoading = false; // Set _isLoading to false after data is fetched
      });
    } catch (e) {
      debugPrint('Error fetching menu data: $e');
      setState(() {
        _isLoadingMenu = false;
        _isLoading = false; // Set _isLoading to false even on error
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfigProvider>();
    final auth = context.watch<AuthProvider>();
    final cart = context.watch<CartProvider>();
    final restaurantId = auth.restaurantId;

    if (restaurantId == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_isLoadingMenu) return const Center(child: CircularProgressIndicator());

    final filteredItems = _activeCategoryIndex == 0 
      ? _menuItems 
      : _menuItems.where((item) => item.category == _categories[_activeCategoryIndex]).toList();

    return RefreshIndicator(
      onRefresh: () => _fetchMenuData(restaurantId),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMenuHeader(config),
            _buildCategorySelector(),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 32, 24, 16),
              child: Text('Plats Populaires', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
            if (filteredItems.isEmpty) 
              const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('Aucun article trouvé'))),
            GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.75,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: filteredItems.length,
              itemBuilder: (context, index) {
                return _buildDishCard(filteredItems[index], config, config.isRestaurantOpen);
              },
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuHeader(AppConfigProvider config) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            config.translate('welcome'),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
          ),
          Text(
            config.translate('order_now'),
            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () async {
              final url = 'https://www.google.com/maps/search/?api=1&query=${config.latitude},${config.longitude}';
              if (await canLaunchUrl(Uri.parse(url))) {
                await launchUrl(Uri.parse(url));
              }
            },
            child: Row(
              children: [
                const Icon(Icons.location_on, size: 14, color: AppTheme.primaryColor),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    config.address,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500, decoration: TextDecoration.underline),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            decoration: InputDecoration(
              hintText: config.translate('categories'),
              prefixIcon: const Icon(Icons.search, color: AppTheme.primaryColor),
              suffixIcon: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.tune, color: Colors.white, size: 20),
              ),
            ),
          ),
          
          // Manual promotion banner removed to honor HomeScreen implementation
          
          if (!config.isActive || !config.isRestaurantOpen)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              margin: const EdgeInsets.only(top: 16),
              decoration: BoxDecoration(
                color: (!config.isActive) ? Colors.red.shade50 : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: (!config.isActive) ? Colors.red.shade100 : Colors.orange.shade100),
              ),
              child: Row(
                children: [
                  Icon(Icons.lock, color: (!config.isActive) ? Colors.red : Colors.orange, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      (!config.isActive) 
                        ? 'Ce restaurant est actuellement indisponible' 
                        : 'Ce restaurant est actuellement fermé',
                      style: TextStyle(color: (!config.isActive) ? Colors.red : Colors.orange.shade900, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategorySelector() {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final isActive = _activeCategoryIndex == index;
          return GestureDetector(
            onTap: () => setState(() => _activeCategoryIndex = index),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: isActive ? AppTheme.primaryColor : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: isActive ? null : Border.all(color: Colors.grey.shade300),
              ),
              alignment: Alignment.center,
              child: Text(
                _categories[index],
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDishCard(MenuItem item, AppConfigProvider config, bool isRestaurantOpen) {
    final bool isOutOfStock = item.trackStock && item.stockQuantity <= 0;
    final bool canAdd = isRestaurantOpen && !isOutOfStock && config.isActive;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: ColorFiltered(
                    colorFilter: (config.isActive && config.isRestaurantOpen) 
                      ? const ColorFilter.mode(Colors.transparent, BlendMode.multiply)
                      : const ColorFilter.matrix([
                          0.2126, 0.7152, 0.0722, 0, 0,
                          0.2126, 0.7152, 0.0722, 0, 0,
                          0.2126, 0.7152, 0.0722, 0, 0,
                          0,      0,      0,      1, 0,
                        ]),
                    child: Image.network(
                      ApiService.buildImageUrl(item.imageUrl),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.restaurant_rounded, color: Colors.grey),
                      ),
                    ),
                  ),
                ),
                ),
                if (isOutOfStock)
                  Positioned.fill(
                    child: Container(
                      margin: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Center(
                        child: Text(
                          'RUPTURE\nDE STOCK',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(item.category, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${item.price} ${config.translate('currency')}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                      GestureDetector(
                      onTap: canAdd ? () {
                        if (item.customizationOptions.isNotEmpty) {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => CustomizationBottomSheet(
                              item: item,
                              onConfirm: (options) {
                                context.read<CartProvider>().addItem(item, options: options);
                                _showAddedSnackBar(context, item, config);
                              },
                            ),
                          );
                        } else {
                          context.read<CartProvider>().addItem(item);
                          _showAddedSnackBar(context, item, config);
                        }
                        Feedback.forTap(context);
                      } : () {
                         ScaffoldMessenger.of(context).clearSnackBars();
                         String message = 'Le restaurant est actuellement fermé.';
                         if (isOutOfStock) message = 'Ce plat est en rupture de stock.';
                         if (!config.isActive) message = 'Le restaurant est temporairement indisponible.';
                         
                         ScaffoldMessenger.of(context).showSnackBar(
                           SnackBar(
                             content: Text(message),
                             backgroundColor: Colors.red,
                           ),
                         );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: canAdd ? AppTheme.primaryColor : Colors.grey,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(isOutOfStock ? Icons.block : Icons.add, color: Colors.white, size: 24),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAddedSnackBar(BuildContext context, MenuItem item, AppConfigProvider config) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Text('${item.name} ${config.translate('add_to_cart')}'),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

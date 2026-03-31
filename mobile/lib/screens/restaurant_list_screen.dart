import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';
import 'package:restaurant_mobile/services/api_service.dart';
import 'package:restaurant_mobile/services/restaurant_api_service.dart';
import 'package:restaurant_mobile/services/promotion_service.dart';
import 'package:restaurant_mobile/theme.dart';

class RestaurantListScreen extends StatefulWidget {
  const RestaurantListScreen({super.key});

  @override
  State<RestaurantListScreen> createState() => _RestaurantListScreenState();
}

class _RestaurantListScreenState extends State<RestaurantListScreen> {
  List<dynamic> _restaurants = [];
  List<dynamic> _promotions = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchRestaurantsAndPromotions();
  }

  Future<void> _fetchRestaurantsAndPromotions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait([
        RestaurantApiService.getActiveRestaurants(),
        //PromotionApiService.getActivePromotions(), // This call remains the same, assuming PromotionService now contains the correct implementation
        ApiService.getActivePromotions(),
      ]);
      setState(() {
        _restaurants = results[0];
        _promotions = results[1];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur de chargement des données: $e';
        _isLoading = false;
      });
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choisir un Restaurant'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : _errorMessage != null
          ? Center(child: Text(_errorMessage!))
          : _restaurants.isEmpty
            ? const Center(child: Text('Aucun restaurant disponible.'))
            : RefreshIndicator(
                onRefresh: _fetchRestaurantsAndPromotions,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _restaurants.length,
                  itemBuilder: (context, index) {
                    final data = _restaurants[index];
                    final id = data['id'].toString();
                    final name = data['name'] ?? 'Restaurant sans nom';
                    final address = data['address'] ?? 'Adresse inconnue';
                    final logoUrl = data['logoUrl'] != null ? ApiService.buildImageUrl(data['logoUrl']) : null;
                    final isOpen = data['isOpen'] ?? true;
                    final isActive = data['isActive'] ?? true;
                    
                    final activePromo = _promotions.cast<dynamic>().indexWhere((p) => p['restaurantId'] == id) != -1
                        ? _promotions.firstWhere((p) => p['restaurantId'] == id)
                        : null;

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: InkWell(
                        onTap: !isActive ? null : () {
                          context.read<AuthProvider>().setRestaurantId(id);
                          context.read<AppConfigProvider>().loadRestaurant(id);
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          children: [
                            ColorFiltered(
                              colorFilter: (isActive && isOpen) 
                                ? const ColorFilter.mode(Colors.transparent, BlendMode.multiply)
                                : const ColorFilter.matrix([
                                    0.2126, 0.7152, 0.0722, 0, 0,
                                    0.2126, 0.7152, 0.0722, 0, 0,
                                    0.2126, 0.7152, 0.0722, 0, 0,
                                    0,      0,      0,      1, 0,
                                  ]),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    height: 150,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade200,
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                      image: logoUrl != null 
                                         ? DecorationImage(image: NetworkImage(logoUrl), fit: BoxFit.cover)
                                         : null,
                                    ),
                                    child: logoUrl == null 
                                        ? Icon(Icons.restaurant, size: 64, color: Colors.grey.shade400)
                                        : null,
                                  ),
                                  
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                name,
                                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: isOpen ? Colors.green.shade100 : Colors.red.shade100,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                isOpen ? 'Ouvert' : 'Fermé',
                                                style: TextStyle(
                                                  color: isOpen ? Colors.green.shade800 : Colors.red.shade800,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            const Icon(Icons.location_on, size: 16, color: Colors.grey),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                address,
                                                style: TextStyle(color: Colors.grey.shade600),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (activePromo != null)
                                          Container(
                                            margin: const EdgeInsets.only(top: 12),
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: Colors.orange.shade50,
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: Colors.orange.shade200),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.local_offer, size: 14, color: Colors.orange),
                                                const SizedBox(width: 6),
                                                Flexible(
                                                  child: Text(
                                                    activePromo['title'],
                                                    style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 13),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                             if (!isActive || !isOpen)
                              Positioned.fill(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(isActive ? 0.4 : 0.6),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: isActive ? Colors.orange : Colors.red,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(isActive ? Icons.lock_clock : Icons.lock, color: Colors.white, size: 16),
                                          const SizedBox(width: 8),
                                          Text(
                                            isActive ? 'FERMÉ' : 'DÉSACTIVÉ',
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
    );
  }
}

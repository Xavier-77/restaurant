import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';
import 'package:restaurant_mobile/widgets/order_card.dart';
import 'package:restaurant_mobile/screens/orders_history_screen.dart';
import 'package:restaurant_mobile/services/order_api_service.dart';
import 'package:restaurant_mobile/models/order.dart' as model;

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<List<model.Order>> _ordersFuture;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  void _loadOrders() {
    final auth = context.read<AuthProvider>();
    if (auth.restaurantId != null) {
      _ordersFuture = OrderApiService.getOrders(auth.restaurantId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final config = context.watch<AppConfigProvider>();
    final restaurantId = auth.restaurantId;

    if (restaurantId == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(config.translate('recent_orders')),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _loadOrders();
          });
        },
        child: FutureBuilder<List<model.Order>>(
          future: _ordersFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('Erreur: ${snapshot.error}'));
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            
            final allOrders = snapshot.data ?? [];
            final now = DateTime.now();
            final todayOrders = allOrders.where((order) {
              return order.createdAt.year == now.year && order.createdAt.month == now.month && order.createdAt.day == now.day;
            }).toList();

            return _buildOrderList(context, todayOrders, config);
          },
        ),
      ),
    );
  }

  Widget _buildOrderList(BuildContext context, List<model.Order> orders, AppConfigProvider config) {
    return Column(
      children: [
        Expanded(
          child: orders.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long_outlined, size: 80, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      const Text("Aucune commande aujourd'hui", style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12.0),
                      child: Text('Aujourd\'hui', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                    ),
                    ...orders.map((order) => OrderCard(
                      order: order.toMap(),
                      onOrderChanged: () {
                        setState(() {
                          _loadOrders();
                        });
                      },
                    )),
                  ],
                ),
        ),
        _buildHistoryButton(context),
      ],
    );
  }

  Widget _buildHistoryButton(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.deepOrange,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const OrdersHistoryScreen()),
            );
          },
          icon: const Icon(Icons.history),
          label: const Text('Voir l\'historique'),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';
import 'package:restaurant_mobile/widgets/order_card.dart';
import 'package:restaurant_mobile/services/order_api_service.dart';
import 'package:restaurant_mobile/models/order.dart' as model;
import 'package:intl/intl.dart';

class OrdersHistoryScreen extends StatefulWidget {
  const OrdersHistoryScreen({super.key});

  @override
  State<OrdersHistoryScreen> createState() => _OrdersHistoryScreenState();
}

class _OrdersHistoryScreenState extends State<OrdersHistoryScreen> {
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des commandes'),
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
            
            final allOrders = (snapshot.data ?? []).map((o) => o.toMap()).toList();
            return _buildHistoryBody(context, allOrders, config, auth);
          },
        ),
      ),
    );
  }

  Widget _buildHistoryBody(BuildContext context, List<Map<String, dynamic>> allOrders, AppConfigProvider config, AuthProvider auth) {
    // Sort client-side
    allOrders.sort((a, b) {
      final dateA = _parseDate(a['createdAt']);
      final dateB = _parseDate(b['createdAt']);
      return dateB.compareTo(dateA); // Descending
    });

    final now = DateTime.now();
    
    final historyOrders = allOrders.where((order) {
      final date = _parseDate(order['createdAt']).toLocal();
      final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
      return !isToday && date.isBefore(now);
    }).toList();

    if (historyOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text("Aucun historique disponible", style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: _buildHistoryGroups(context, historyOrders, config, auth),
    );
  }

  DateTime _parseDate(dynamic date) {
    if (date is String) return DateTime.parse(date);
    if (date is DateTime) return date;
    return DateTime.now();
  }

  List<Widget> _buildHistoryGroups(BuildContext context, List<Map<String, dynamic>> orders, AppConfigProvider config, AuthProvider auth) {
    // Group by Month Year (e.g., "Février 2026")
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    
    for (var order in orders) {
      final date = _parseDate(order['createdAt']).toLocal();
      final key = DateFormat('MMMM yyyy', 'fr_FR').format(date); 
      final capitalizedKey = key.isNotEmpty ? '${key[0].toUpperCase()}${key.substring(1)}' : key;
      grouped.putIfAbsent(capitalizedKey, () => []).add(order);
    }

    return grouped.entries.map((entry) {
      return ExpansionTile(
        title: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold)),
        initiallyExpanded: true,
        children: entry.value.map((order) => OrderCard(
          order: order,
          onOrderChanged: () {
            setState(() {
              _loadOrders();
            });
          },
        )).toList(),
      );
    }).toList();
  }
}

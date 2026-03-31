import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:restaurant_dashboard/models/restaurant_order.dart';
import 'package:restaurant_dashboard/services/database_service.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'package:restaurant_dashboard/providers/app_config_provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'dart:async';
import '../../services/sse_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  late DatabaseService _db;
  StreamSubscription? _sseSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.restaurantId != null) {
        SseService().startListening(auth.restaurantId!);
        _sseSubscription = SseService().eventStream.listen((event) {
          _db.refreshOrders();
        });
      }
    });
  }

  @override
  void dispose() {
    _sseSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _db = DatabaseService(restaurantId: auth.restaurantId);
  }


  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<RestaurantOrder>>(
      stream: _db.getOrders(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: SpinKitPulse(color: AppTheme.primaryColor));
        }
        if (snapshot.hasError) {
          return Center(child: Text('Erreur: ${snapshot.error}'));
        }
        
        final orders = snapshot.data ?? [];
        if (orders.isEmpty) {
          return const Center(child: Text('Aucune donnée disponible pour l\'analyse.'));
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 24),
              _buildWeeklySummary(orders),
              const SizedBox(height: 32),
              _buildMainCharts(orders),
              const SizedBox(height: 32),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: _buildTopDishes(orders)),
                  const SizedBox(width: 32),
                  Expanded(flex: 3, child: _buildTopClients(orders)),
                ],
              ),
              const SizedBox(height: 32),
              _buildKeyMetrics(orders),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analytiques Avancées',
          style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Statistiques détaillées de votre restaurant',
          style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7), fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildWeeklySummary(List<RestaurantOrder> orders) {
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 7));
    
    final weeklyOrders = orders
        .where((o) =>
            o.createdAt.isAfter(sevenDaysAgo) &&
            (o.paymentStatus.toLowerCase() == 'paid' || o.isCashRecorded) &&
            o.status.toLowerCase() != 'cancelled')
        .toList();
    final totalRevenue = weeklyOrders.fold(0.0, (sum, o) => sum + o.totalAmount);
    final totalOrders = weeklyOrders.length;
    
    // Previous week for comparison
    final fourteenDaysAgo = now.subtract(const Duration(days: 14));
    final prevWeeklyOrders = orders
        .where((o) =>
            o.createdAt.isAfter(fourteenDaysAgo) &&
            o.createdAt.isBefore(sevenDaysAgo) &&
            (o.paymentStatus.toLowerCase() == 'paid' || o.isCashRecorded) &&
            o.status.toLowerCase() != 'cancelled')
        .toList();
    final prevTotalRevenue = prevWeeklyOrders.fold(0.0, (sum, o) => sum + o.totalAmount);
    
    double growth = 0;
    if (prevTotalRevenue > 0) {
      growth = ((totalRevenue - prevTotalRevenue) / prevTotalRevenue) * 100;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Résumé Hebdomadaire', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 24),
            Row(
              children: [
                _buildSummaryItem(
                  'Revenus Sept Jours',
                  NumberFormat.currency(symbol: 'CFA ', decimalDigits: 0).format(totalRevenue),
                  Icons.account_balance_wallet_outlined,
                  AppTheme.primaryColor,
                  suffix: growth != 0 ? '${growth > 0 ? '+' : ''}${growth.toStringAsFixed(1)}%' : null,
                  suffixColor: growth >= 0 ? Colors.green : Colors.red,
                ),
                const VerticalDivider(width: 40),
                _buildSummaryItem(
                  'Commandes Totales',
                  totalOrders.toString(),
                  Icons.shopping_bag_outlined,
                  Colors.blue,
                ),
                const VerticalDivider(width: 40),
                _buildSummaryItem(
                  'Panier Moyen',
                  NumberFormat.currency(symbol: 'CFA ', decimalDigits: 0).format(totalOrders > 0 ? totalRevenue / totalOrders : 0),
                  Icons.insights,
                  Colors.purple,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon, Color color, {String? suffix, Color? suffixColor}) {
    return Expanded(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: AppTheme.secondaryTextColor, fontSize: 12)),
                Row(
                  children: [
                    Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                    if (suffix != null) ...[
                      const SizedBox(width: 8),
                      Text(suffix, style: TextStyle(color: suffixColor, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainCharts(List<RestaurantOrder> orders) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Évolution des Revenus (7 derniers jours)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 32),
            SizedBox(
              height: 300,
              child: LineChart(_buildRevenueChartData(orders)),
            ),
          ],
        ),
      ),
    );
  }

  LineChartData _buildRevenueChartData(List<RestaurantOrder> orders) {
    // Group revenue by date for the last 7 days
    Map<String, double> revenueByDay = {};
    final now = DateTime.now();
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateStr = DateFormat('dd/MM').format(date);
      revenueByDay[dateStr] = 0.0;
    }

    for (var order in orders) {
      if ((order.paymentStatus.toLowerCase() == 'paid' || order.isCashRecorded) && order.status.toLowerCase() != 'cancelled') {
        final dateStr = DateFormat('dd/MM').format(order.createdAt);
        if (revenueByDay.containsKey(dateStr)) {
          revenueByDay[dateStr] = (revenueByDay[dateStr] ?? 0) + order.totalAmount;
        }
      }
    }

    final spots = revenueByDay.entries.toList().asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.value);
    }).toList();

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (value) => FlLine(
          color: Theme.of(context).dividerColor.withOpacity(0.1), 
          strokeWidth: 1,
        ),
      ),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              if (value.toInt() >= 0 && value.toInt() < revenueByDay.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    revenueByDay.keys.elementAt(value.toInt()), 
                    style: TextStyle(
                      fontSize: 10, 
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                );
              }
              return const Text('');
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) => Text(
              NumberFormat.compact().format(value), 
              style: TextStyle(
                fontSize: 10,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
            reservedSize: 40,
          ),
        ),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: AppTheme.primaryColor,
          barWidth: 4,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(
            show: true,
            color: AppTheme.primaryColor.withOpacity(0.1),
          ),
        ),
      ],
    );
  }

  Widget _buildTopClients(List<RestaurantOrder> orders) {
    Map<String, double> clientSpending = {};
    Map<String, int> clientOrders = {};
    
    for (var order in orders) {
      if ((order.paymentStatus.toLowerCase() == 'paid' || order.isCashRecorded) && order.status.toLowerCase() != 'cancelled') {
        final phone = order.customerPhone ?? order.paymentNumber ?? 'Inconnu';
        clientSpending[phone] = (clientSpending[phone] ?? 0) + order.totalAmount;
        clientOrders[phone] = (clientOrders[phone] ?? 0) + 1;
      }
    }

    final sortedClients = clientSpending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    final topClients = sortedClients.take(5).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Clients les plus Fidèles (VIP)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 24),
            ...topClients.map((client) {
              final index = topClients.indexOf(client);
              final spending = NumberFormat.currency(symbol: 'CFA ', decimalDigits: 0).format(client.value);
              final ordersCount = clientOrders[client.key] ?? 0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(Icons.person_outline, size: 16, color: AppTheme.primaryColor),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(client.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text('$ordersCount commandes', style: const TextStyle(color: AppTheme.secondaryTextColor, fontSize: 12)),
                        ],
                      ),
                    ),
                    Text(spending, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }


  Widget _buildTopDishes(List<RestaurantOrder> orders) {
    Map<String, int> itemCounts = {};
    for (var order in orders) {
      for (var item in order.items) {
        itemCounts[item.name] = (itemCounts[item.name] ?? 0) + item.quantity;
      }
    }

    final sortedItems = itemCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    final topItems = sortedItems.take(5).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Plats les Plus Populaires', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 24),
            ...topItems.map((item) {
              final index = topItems.indexOf(item);
              return Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: index == 0 ? Colors.amber.withOpacity(0.2) : Colors.grey.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          (index + 1).toString(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: index == 0 ? Colors.amber.shade700 : Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(child: Text(item.key, style: const TextStyle(fontWeight: FontWeight.w500))),
                    Text('${item.value} ventes', style: const TextStyle(color: AppTheme.secondaryTextColor)),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyMetrics(List<RestaurantOrder> orders) {
    final paidOrders = orders
        .where((o) =>
            (o.paymentStatus.toLowerCase() == 'paid' || o.isCashRecorded) &&
            o.status.toLowerCase() != 'cancelled')
        .toList();
    final totalRevenue = paidOrders.fold(0.0, (sum, o) => sum + o.totalAmount);
    final avgOrder = paidOrders.isEmpty ? 0.0 : totalRevenue / paidOrders.length;
    
    final cancelledCount = orders.where((o) => o.status.toLowerCase() == 'cancelled').length;
    final cancelRate = orders.isEmpty ? 0.0 : (cancelledCount / orders.length) * 100;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Indicateurs Clés', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 24),
            _MetricTile(
              label: 'Panier Moyen',
              value: NumberFormat.currency(symbol: 'CFA ', decimalDigits: 0).format(avgOrder),
              icon: Icons.shopping_cart_outlined,
              color: Colors.blue,
            ),
            const Divider(height: 32),
            _MetricTile(
              label: 'Taux d\'annulation',
              value: '${cancelRate.toStringAsFixed(1)}%',
              icon: Icons.cancel_outlined,
              color: Colors.red,
            ),
            const Divider(height: 32),
            _MetricTile(
              label: 'Engagement Client',
              value: 'Élevé',
              icon: Icons.trending_up,
              color: Colors.green,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricTile({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: AppTheme.secondaryTextColor, fontSize: 12)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:restaurant_dashboard/models/restaurant_order.dart';
import 'package:restaurant_dashboard/services/database_service.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'package:restaurant_dashboard/providers/app_config_provider.dart';
import 'package:csv/csv.dart';
import 'dart:convert';
import 'dart:html' as html;

class ClientsManagementScreen extends StatefulWidget {
  const ClientsManagementScreen({super.key});

  @override
  State<ClientsManagementScreen> createState() => _ClientsManagementScreenState();
}

class _ClientsManagementScreenState extends State<ClientsManagementScreen> {
  late DatabaseService _db;
  String _searchQuery = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _db = DatabaseService(restaurantId: auth.restaurantId);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        const SizedBox(height: 32),
        Expanded(
          child: StreamBuilder<List<RestaurantOrder>>(
            stream: _db.getOrders(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: SpinKitPulse(color: AppTheme.primaryColor));
              }
              if (snapshot.hasError) {
                return Center(child: Text('Erreur: ${snapshot.error}'));
              }
              
              final allOrders = snapshot.data ?? [];
              
              // Group orders by client phone number
              final Map<String, _ClientSummary> clients = {};
              for (var order in allOrders) {
                final phone = order.customerPhone ?? order.paymentNumber ?? 'Inconnu';
                if (phone == 'Inconnu' && _searchQuery.isNotEmpty) continue;
                
                if (!clients.containsKey(phone)) {
                  clients[phone] = _ClientSummary(
                    phone: phone,
                    name: order.customerName ?? 'Client',
                    orderCount: 0,
                    totalSpent: 0,
                    lastOrder: order.createdAt,
                  );
                }
                
                final summary = clients[phone]!;
                summary.orderCount++;
                summary.totalSpent += order.totalAmount;
                if (order.createdAt.isAfter(summary.lastOrder)) {
                  summary.lastOrder = order.createdAt;
                  if (order.customerName != null) summary.name = order.customerName!;
                }
              }

              // Filter clients based on search query
              final filteredClients = clients.values.where((client) {
                final searchLower = _searchQuery.toLowerCase();
                return client.phone.contains(searchLower) || 
                       client.name.toLowerCase().contains(searchLower);
              }).toList()
                ..sort((a, b) => b.lastOrder.compareTo(a.lastOrder));

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   _buildSearchAndActions(filteredClients),
                  const SizedBox(height: 24),
                  Expanded(
                    child: filteredClients.isEmpty 
                      ? _buildEmptyState() 
                      : _buildClientsTable(filteredClients, allOrders),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Gestion des Clients',
          style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Liste des clients uniques et leur historique d\'achat',
          style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7), fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildSearchAndActions(List<_ClientSummary> clients) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          width: 400,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: TextField(
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: const InputDecoration(
              hintText: 'Rechercher par numéro ou nom...',
              prefixIcon: Icon(Icons.search, color: AppTheme.secondaryTextColor),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
        ElevatedButton.icon(
          onPressed: clients.isEmpty ? null : () => _exportToCSV(clients),
          icon: const Icon(Icons.download),
          label: const Text('Exporter CSV'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  void _exportToCSV(List<_ClientSummary> clients) {
    List<List<dynamic>> rows = [];
    
    // Header
    rows.add(["Numéro", "Nom", "Commandes", "Dépenses Totales", "Dernière Visite", "Statut"]);
    
    // Data
    for (var client in clients) {
      final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(client.lastOrder);
      final isVIP = client.orderCount >= 3 || client.totalSpent >= 30000;
      
      rows.add([
        client.phone, 
        client.name, 
        client.orderCount, 
        client.totalSpent, 
        dateStr, 
        isVIP ? "VIP" : "Régulier"
      ]);
    }
    
    String csv = const ListToCsvConverter().convert(rows);
    
    final bytes = utf8.encode(csv);
    final blob = html.Blob([bytes]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.document.createElement('a') as html.AnchorElement
      ..href = url
      ..style.display = 'none'
      ..download = 'liste_clients_uniques_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv';
    html.document.body!.children.add(anchor);
    anchor.click();
    html.document.body!.children.remove(anchor);
    html.Url.revokeObjectUrl(url);
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline_rounded, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(_searchQuery.isEmpty ? 'Aucun client enregistré' : 'Aucun client trouvé pour "$_searchQuery"', 
            style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7), fontSize: 18)),
        ],
      ),
    );
  }

  Widget _buildClientsTable(List<_ClientSummary> clients, List<RestaurantOrder> allOrders) {
    return Card(
      child: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Numéro')),
                DataColumn(label: Text('Nom')),
                DataColumn(label: Text('Commandes')),
                DataColumn(label: Text('Dépenses Totales')),
                DataColumn(label: Text('Dernière Visite')),
              ],
              rows: clients.map((client) {
                final lastVisitStr = DateFormat('dd/MM HH:mm').format(client.lastOrder);
                final priceStr = NumberFormat.currency(symbol: 'CFA ', decimalDigits: 0).format(client.totalSpent);
                final isVIP = client.orderCount >= 3 || client.totalSpent >= 30000;
                
                return DataRow(cells: [
                  DataCell(Row(
                    children: [
                      Text(client.phone, style: const TextStyle(fontWeight: FontWeight.bold)),
                      if (isVIP) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.amber.shade700, width: 0.5),
                          ),
                          child: Text(
                            'VIP',
                            style: TextStyle(color: Colors.amber.shade700, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ],
                  )),
                  DataCell(Text(client.name)),
                  DataCell(Text(client.orderCount.toString())),
                  DataCell(Text(priceStr, style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold))),
                  DataCell(Text(lastVisitStr)),
                ]);
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  DateTime _parseDate(dynamic date) {
    if (date == null) return DateTime.now();
    if (date is DateTime) return date;
    if (date is String) return DateTime.parse(date);
    return DateTime.now();
  }
}

class _ClientSummary {
  final String phone;
  String name;
  int orderCount;
  double totalSpent;
  DateTime lastOrder;

  _ClientSummary({
    required this.phone,
    required this.name,
    required this.orderCount,
    required this.totalSpent,
    required this.lastOrder,
  });
}

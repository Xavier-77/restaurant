import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:restaurant_dashboard/services/database_service.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'dart:html' as html;
import 'package:csv/csv.dart';
import 'dart:convert';
import 'package:provider/provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'package:restaurant_dashboard/services/printing_service.dart';

class TicketsManagementScreen extends StatefulWidget {
  const TicketsManagementScreen({super.key});


  @override
  State<TicketsManagementScreen> createState() => _TicketsManagementScreenState();
}

class _TicketsManagementScreenState extends State<TicketsManagementScreen> {
  late DatabaseService _db;
  bool _showHistory = false;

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
        _buildTabs(),
        const SizedBox(height: 16),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _db.getTickets(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: SpinKitPulse(color: AppTheme.primaryColor));
              }
              if (snapshot.hasError) {
                return Center(child: Text('Erreur: ${snapshot.error}'));
              }
              final tickets = snapshot.data ?? [];

              if (tickets.isEmpty) {
                return _buildEmptyState();
              }

              // Grouping Logic
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);

              final todayTickets = tickets.where((ticket) {
                final generatedAt = ticket['generatedAt'];
                if (generatedAt == null) return false;
                final date = _parseDate(generatedAt);
                return date.isAfter(today);
              }).toList();

              final historyTickets = tickets.where((ticket) {
                final generatedAt = ticket['generatedAt'];
                if (generatedAt == null) return true;
                final date = _parseDate(generatedAt);
                return date.isBefore(today);
              }).toList();

              if (_showHistory) {
                return _buildHistoryView(historyTickets);
              } else {
                return _buildTicketsTable(todayTickets, "Tickets d'aujourd'hui");
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gestion des Tickets',
              style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Validez et suivez les tickets des clients',
              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7), fontSize: 16),
            ),
          ],
        ),
        ElevatedButton.icon(
          onPressed: () => _exportToCsv(),
          icon: const Icon(Icons.download),
          label: const Text('Exporter tout (CSV)'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildTabs() {
    return Row(
      children: [
        _buildTabButton("Aujourd'hui", !_showHistory, () => setState(() => _showHistory = false)),
        const SizedBox(width: 16),
        _buildTabButton("Historique", _showHistory, () => setState(() => _showHistory = true)),
      ],
    );
  }

  Widget _buildTabButton(String title, bool isActive, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
          border: isActive ? null : Border.all(color: Colors.grey.shade300),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.grey.shade600,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.confirmation_number_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('Aucun ticket trouvé', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7), fontSize: 18)),
        ],
      ),
    );
  }

  Widget _buildHistoryView(List<Map<String, dynamic>> tickets) {
    if (tickets.isEmpty) return const Center(child: Text("Aucun historique pour le moment"));

    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (var ticket in tickets) {
      final generatedAt = ticket['generatedAt'];
      final date = _parseDate(generatedAt);
      final key = DateFormat('MMMM yyyy', 'fr_FR').format(date); 
      grouped.putIfAbsent(key, () => []).add(ticket);
    }

    return ListView(
      children: grouped.entries.map((entry) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
             Padding(
              padding: const EdgeInsets.symmetric(vertical: 16.0),
              child: Text(entry.key, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey)),
            ),
            _buildTicketsTable(entry.value, entry.key, isHistory: true),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildTicketsTable(List<Map<String, dynamic>> tickets, String title, {bool isHistory = false}) {
    return Card(
      elevation: isHistory ? 2 : 4,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
            columns: const [
              DataColumn(label: Text('Code')),
              DataColumn(label: Text('Statut')),
              DataColumn(label: Text('Articles')),
              DataColumn(label: Text('Paiement')),
              DataColumn(label: Text('Localisation')),
              DataColumn(label: Text('Montant')),
              DataColumn(label: Text('Arrivée')),
              DataColumn(label: Text('Généré le')),
              DataColumn(label: Text('Actions')),
            ],
            rows: tickets.map((ticket) {
              final date = _parseDate(ticket['generatedAt']);
              final generatedAt = ticket['generatedAt'] != null
                  ? DateFormat('dd/MM HH:mm').format(date)
                  : 'N/A';
              
              final items = (ticket['items'] as List<dynamic>?)
                  ?.map((item) => "${item['quantity']}x ${item['name']}")
                  .join(", ") ?? 'N/A';
              
              final isCancelled = ticket['status']?.toLowerCase() == 'cancelled';

              return DataRow(
                color: isCancelled ? WidgetStateProperty.all(Colors.red.withOpacity(0.18)) : null,
                cells: [
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCancelled) const Icon(Icons.cancel, color: Colors.red, size: 16),
                        if (isCancelled) const SizedBox(width: 4),
                        Text(ticket['ticketCode'] ?? 'N/A', 
                             style: TextStyle(fontWeight: FontWeight.bold, 
                             color: isCancelled ? Colors.red : null,
                             decoration: isCancelled ? TextDecoration.lineThrough : null)),
                      ],
                    ),
                  ),
                  DataCell(_buildStatusChip(ticket['status'])),
                  DataCell(Tooltip(message: items, child: Text(items, overflow: TextOverflow.ellipsis, maxLines: 1))),
                   DataCell(Text(ticket['paymentNumber'] ?? 'N/A')),
                   DataCell(_BlurredLocationWidget(
                     location: ticket['location'] ?? 'Sur place',
                     expiry: ticket['locationExpiry'] != null ? _parseDate(ticket['locationExpiry']) : null,
                   )),
                   DataCell(Text('${ticket['totalAmount'] ?? 0} FCFA')),
                   DataCell(Text(ticket['arrivalTime'] ?? 'N/A')),
                   DataCell(Text(generatedAt)),
                   DataCell(_buildActions(ticket)),
                 ],
               );
             }).toList(),
           ),
         ),
       );
   }
 
   Widget _buildStatusChip(String? status) {
    Color color;
    String label = status?.toUpperCase() ?? 'INCONNU';
    
    switch (status?.toLowerCase()) {
      case 'active':
        color = Colors.green;
        label = 'ACTIF';
        break;
      case 'used':
        color = Colors.grey;
        label = 'UTILISÉ';
        break;
      case 'cancelled':
        color = Colors.red;
        label = 'ANNULÉ';
        break;
      default:
        color = Colors.blue;
    }

    return IntrinsicWidth(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(Map<String, dynamic> ticket) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.print, size: 20),
          onPressed: () => PrintingService.printTicket(ticket),
          tooltip: 'Imprimer le ticket',
        ),
        if (ticket['status'] == 'active')
          IconButton(
            icon: const Icon(Icons.check_circle_outline, color: Colors.green, size: 22),
            onPressed: () => _db.updateTicketStatus(ticket['id'], 'used'),
            tooltip: 'Valider le ticket',
          ),
      ],
    );
  }


  Future<void> _exportToCsv() async {
    try {
       // Fetch all tickets. See _exportToCsv in OrdersListScreen for logic comments.
       // Assuming getTickets fetches recent/all.
       final snapshot = await DatabaseService().getTickets().first; 
       
       List<List<dynamic>> rows = [];
       rows.add(["Code Ticket", "Date", "Montant (FCFA)", "Articles", "Statut", "Arrivée", "Lieu", "Paiement"]); 

       for (var ticket in snapshot) {
         final date = _parseDate(ticket['generatedAt']);
         final dateStr = ticket['generatedAt'] != null ? DateFormat('yyyy-MM-dd HH:mm').format(date) : "";
         
         final items = (ticket['items'] as List<dynamic>?)?.map((i) => "${i['quantity']}x ${i['name']}").join(", ") ?? "";

         rows.add([
           ticket['ticketCode'],
           dateStr,
           ticket['totalAmount'],
           items,
           ticket['status'],
           ticket['arrivalTime'],
           ticket['location'],
           ticket['paymentNumber']
         ]);
       }

       String csvData = const ListToCsvConverter().convert(rows);
       
       final bytes = utf8.encode(csvData);
       final blob = html.Blob([bytes]);
       final url = html.Url.createObjectUrlFromBlob(blob);
       final anchor = html.AnchorElement(href: url)
         ..setAttribute("download", "tous_les_tickets.csv")
         ..click();
       html.Url.revokeObjectUrl(url);

    } catch (e) {
      debugPrint("Export Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur export: $e')));
    }
  }

  DateTime _parseDate(dynamic date) {
    if (date == null) return DateTime.now();
    if (date is DateTime) return date;
    if (date is String) return DateTime.parse(date);
    return DateTime.now();
  }
}

class _BlurredLocationWidget extends StatefulWidget {
  final String location;
  final DateTime? expiry;

  const _BlurredLocationWidget({required this.location, this.expiry});

  @override
  State<_BlurredLocationWidget> createState() => _BlurredLocationWidgetState();
}

class _BlurredLocationWidgetState extends State<_BlurredLocationWidget> {
  bool _isRevealed = false;

  @override
  Widget build(BuildContext context) {
    if (widget.location == 'Sur place') return const Text('Sur place');
    
    final bool isExpired = widget.expiry != null && DateTime.now().isAfter(widget.expiry!);
    
    if (isExpired) {
       return const Text('Donnée expirée', style: TextStyle(color: Colors.red, fontStyle: FontStyle.italic, fontSize: 12));
    }

    return InkWell(
      onTap: () {
        setState(() {
          _isRevealed = !_isRevealed;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: _isRevealed ? Colors.transparent : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          _isRevealed ? widget.location : '••••••••••••',
          style: TextStyle(
            color: _isRevealed ? null : Colors.grey.shade400,
            letterSpacing: _isRevealed ? null : 2,
          ),
        ),
      ),
    );
  }
}

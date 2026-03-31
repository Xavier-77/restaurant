import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';
import 'package:restaurant_mobile/widgets/ticket_card.dart';
import 'package:restaurant_mobile/services/ticket_api_service.dart';
import 'package:restaurant_mobile/models/ticket.dart' as model;
import 'package:intl/intl.dart';

class TicketsHistoryScreen extends StatefulWidget {
  const TicketsHistoryScreen({super.key});

  @override
  State<TicketsHistoryScreen> createState() => _TicketsHistoryScreenState();
}

class _TicketsHistoryScreenState extends State<TicketsHistoryScreen> {
  late Future<List<model.Ticket>> _ticketsFuture;

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  void _loadTickets() {
    final auth = context.read<AuthProvider>();
    if (auth.restaurantId != null) {
      _ticketsFuture = TicketApiService.getTickets(auth.restaurantId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des tickets'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _loadTickets();
          });
        },
        child: FutureBuilder<List<model.Ticket>>(
          future: _ticketsFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('Erreur: ${snapshot.error}'));
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            
            final allTickets = (snapshot.data ?? []).map((t) => t.toMap()).toList();
            return _buildHistoryBody(allTickets);
          },
        ),
      ),
    );
  }

  Widget _buildHistoryBody(List<Map<String, dynamic>> allTickets) {
    // Sort client-side
    allTickets.sort((a, b) {
      final dateA = _parseDate(a['generatedAt']);
      final dateB = _parseDate(b['generatedAt']);
      return dateB.compareTo(dateA); // Descending
    });

    final now = DateTime.now();
    
    final historyTickets = allTickets.where((ticket) {
      final date = _parseDate(ticket['generatedAt']).toLocal();
      final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
      return !isToday && date.isBefore(now);
    }).toList();

    if (historyTickets.isEmpty) {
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
      children: _buildHistoryGroups(historyTickets),
    );
  }

  DateTime _parseDate(dynamic date) {
    if (date is String) return DateTime.parse(date);
    if (date is DateTime) return date;
    return DateTime.now();
  }

  List<Widget> _buildHistoryGroups(List<Map<String, dynamic>> tickets) {
    // Group by Month Year
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    
    for (var ticket in tickets) {
      final date = _parseDate(ticket['generatedAt']).toLocal();
      final key = DateFormat('MMMM yyyy', 'fr_FR').format(date); 
      final capitalizedKey = key.isNotEmpty ? '${key[0].toUpperCase()}${key.substring(1)}' : key;
      grouped.putIfAbsent(capitalizedKey, () => []).add(ticket);
    }

    return grouped.entries.map((entry) {
      return ExpansionTile(
        title: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold)),
        initiallyExpanded: true,
        children: entry.value.map((ticket) => TicketCard(ticket: ticket)).toList(),
      );
    }).toList();
  }
}

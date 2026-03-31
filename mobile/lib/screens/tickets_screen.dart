import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';
import 'package:restaurant_mobile/widgets/ticket_card.dart';
import 'package:restaurant_mobile/screens/tickets_history_screen.dart';
import 'package:restaurant_mobile/services/ticket_api_service.dart';
import 'package:restaurant_mobile/models/ticket.dart' as model;

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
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
    final config = context.watch<AppConfigProvider>();
    final restaurantId = auth.restaurantId;

    if (restaurantId == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(config.translate('local_activity')),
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
            
            final allTickets = snapshot.data ?? [];
            final now = DateTime.now();
            final todayTickets = allTickets.where((ticket) {
              return ticket.generatedAt.year == now.year && ticket.generatedAt.month == now.month && ticket.generatedAt.day == now.day;
            }).map((t) => t.toMap()).toList();

            return _buildTicketList(context, todayTickets, config);
          },
        ),
      ),
    );
  }

  Widget _buildTicketList(BuildContext context, List<Map<String, dynamic>> todayTickets, AppConfigProvider config) {
    return Column(
      children: [
        Expanded(
          child: todayTickets.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.confirmation_number_outlined, size: 80, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      const Text("Aucun ticket aujourd'hui", style: TextStyle(color: Colors.grey)),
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
                    ...todayTickets.map((ticket) => TicketCard(ticket: ticket)),
                  ],
                ),
        ),
        // Bottom button to view history
        Container(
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
                  MaterialPageRoute(builder: (context) => const TicketsHistoryScreen()),
                );
              },
              icon: const Icon(Icons.history),
              label: const Text('Voir l\'historique'),
            ),
          ),
        ),
      ],
    );
  }
}

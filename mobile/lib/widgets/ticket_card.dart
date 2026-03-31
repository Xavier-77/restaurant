import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';

class TicketCard extends StatelessWidget {
  final Map<String, dynamic> ticket;

  const TicketCard({super.key, required this.ticket});

  @override
  Widget build(BuildContext context) {
    final DateTime date = _parseDate(ticket['generatedAt']);
    
    final status = ticket['status'] ?? 'active';
    
    Color statusColor;
    IconData statusIcon;
    
    switch (status) {
      case 'active': statusColor = Colors.green; statusIcon = Icons.check_circle; break;
      case 'used': statusColor = Colors.grey; statusIcon = Icons.done_all; break;
      case 'expired': statusColor = Colors.red; statusIcon = Icons.error_outline; break;
      case 'cancelled': statusColor = Colors.red; statusIcon = Icons.cancel; break;
      default: statusColor = Colors.grey; statusIcon = Icons.info_outline;
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.deepOrange,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Ticket #${ticket['ticketNumber'] ?? ticket['ticketCode'] ?? 'N/A'}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, color: statusColor, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        status == 'active' ? 'ACTIF' : status == 'used' ? 'UTILISÉ' : status == 'cancelled' ? 'ANNULÉ' : 'EXPIRÉ',
                        style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('${ticket['totalAmount']} FCFA', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.access_time, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Text('Arrivée: ${ticket['arrivalTime'] ?? 'Non spécifié'}', style: TextStyle(color: Colors.grey.shade600)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Text('${date.day}/${date.month}/${date.year} à ${date.hour}:${date.minute.toString().padLeft(2, '0')}', style: TextStyle(color: Colors.grey.shade600)),
              ],
            ),
            if (ticket['items'] != null && (ticket['items'] as List).isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              const Text('Articles:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              ...(ticket['items'] as List).map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• ${item['quantity']}x ${item['name']}', style: TextStyle(color: Colors.grey.shade700)),
              )),
            ],
          ],
        ),
      ),
    );
  }

  DateTime _parseDate(dynamic date) {
    if (date == null) return DateTime.now();
    if (date is String) return DateTime.parse(date);
    if (date is DateTime) return date;
    return DateTime.now();
  }
}

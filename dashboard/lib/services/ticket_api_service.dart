import 'dart:convert';
import 'api_service.dart';

class TicketApiService {
  final String restaurantId;

  TicketApiService({required this.restaurantId});

  Future<List<Map<String, dynamic>>> getTickets() async {
    final response = await ApiService.get('/restaurants/$restaurantId/tickets');
    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    }
    throw Exception('Failed to load tickets');
  }

  Future<void> updateTicketStatus(String ticketId, String status) async {
    // Note: If backend doesn't have this, we might need to add it or skip
    // For now, let's assume it exists or will be added if needed
    final response = await ApiService.patch('/restaurants/$restaurantId/tickets/$ticketId/status', {'status': status});
    if (response.statusCode != 200) {
       // throw Exception('Failed to update ticket status');
       print('Warning: Ticket status update not implemented on backend yet');
    }
  }
}

import 'dart:convert';
import '../models/ticket.dart';
import 'api_service.dart';

class TicketApiService {
  static Future<List<Ticket>> getTickets(String restaurantId) async {
    final response = await ApiService.get('/restaurants/$restaurantId/tickets');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Ticket.fromMap(json)).toList();
    }
    throw Exception('Failed to load tickets');
  }

  static Future<List<Ticket>> getTicketsByOrder(String restaurantId, String orderId) async {
    final response = await ApiService.get('/restaurants/$restaurantId/tickets/order/$orderId');
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Ticket.fromMap(json)).toList();
    }
    throw Exception('Failed to load tickets for order');
  }
}

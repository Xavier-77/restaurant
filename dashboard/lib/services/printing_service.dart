import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:restaurant_dashboard/models/restaurant_order.dart';

class PrintingService {
  static Future<void> printTicket(dynamic ticketOrOrder) async {
    try {
      final doc = pw.Document();

      // Determine if it's a RestaurantOrder or a Map (Ticket)
      final String orderId = ticketOrOrder is RestaurantOrder 
          ? ticketOrOrder.id 
          : (ticketOrOrder['orderId'] ?? 'N/A');
      
      final String ticketCode = ticketOrOrder is RestaurantOrder 
          ? '' 
          : (ticketOrOrder['ticketCode'] ?? '');

      final List<dynamic> items = ticketOrOrder is RestaurantOrder 
          ? ticketOrOrder.items 
          : (ticketOrOrder['items'] as List<dynamic>? ?? []);

      final double totalAmount = ticketOrOrder is RestaurantOrder 
          ? ticketOrOrder.totalAmount 
          : (ticketOrOrder['totalAmount'] != null ? (ticketOrOrder['totalAmount'] as num).toDouble() : 0.0);

      final DateTime date = ticketOrOrder is RestaurantOrder 
          ? ticketOrOrder.createdAt 
          : _parseDate(ticketOrOrder['generatedAt'] ?? ticketOrOrder['createdAt']);

      final String location = ticketOrOrder is RestaurantOrder 
          ? (ticketOrOrder.location ?? 'Sur place') 
          : (ticketOrOrder['location'] ?? 'Sur place');

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.roll80,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Text(
                    'RESTAURANT',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18),
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Center(
                  child: pw.Text(
                    ticketCode.isNotEmpty ? 'TICKET: $ticketCode' : 'COMMANDE: #${orderId.substring(orderId.length > 5 ? orderId.length - 5 : 0).toUpperCase()}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
                  ),
                ),
                pw.Divider(),
                pw.Text('Date: ${DateFormat('dd/MM/yyyy HH:mm').format(date)}'),
                pw.Text('Lieu: $location'),
                pw.SizedBox(height: 10),
                pw.Text('ARTICLES:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 5),
                if (items.isEmpty)
                   pw.Text('Aucun article renseigné'),
                ...items.map((item) {
                  final name = item is OrderItem ? item.name : (item['name'] ?? 'Inconnu');
                  final qty = item is OrderItem ? item.quantity : (item['quantity'] ?? 1);
                  final price = item is OrderItem ? item.price : (item['price'] ?? 0);
                  return pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('$qty x $name'),
                      pw.Text('${(qty * price)} FCFA'),
                    ],
                  );
                }),
                pw.Divider(),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('TOTAL:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text('$totalAmount FCFA', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Center(
                  child: pw.Text('Merci de votre visite!', style: pw.TextStyle(fontStyle: pw.FontStyle.italic, fontSize: 10)),
                ),
              ],
            );
          },
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => doc.save(),
        name: 'ticket_$orderId',
      );
    } catch (e) {
      print('Erreur d\'impression: $e');
    }
  }

  static DateTime _parseDate(dynamic date) {
    if (date == null) return DateTime.now();
    if (date is DateTime) return date;
    if (date is String) return DateTime.parse(date);
    return DateTime.now();
  }
}


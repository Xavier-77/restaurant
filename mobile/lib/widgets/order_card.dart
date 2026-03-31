import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';
import 'package:restaurant_mobile/screens/order_detail_screen.dart';
import 'package:restaurant_mobile/services/review_service.dart';
import 'package:restaurant_mobile/services/review_api_service.dart';
import 'package:restaurant_mobile/services/order_api_service.dart';

class OrderCard extends StatefulWidget {
  final Map<String, dynamic> order;
  final VoidCallback? onOrderChanged;

  const OrderCard({super.key, required this.order, this.onOrderChanged});

  @override
  State<OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<OrderCard> {
  bool _isCancelling = false;
  late String _currentStatus;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.order['orderStatus'] ?? 'received';
  }

  @override
  void didUpdateWidget(covariant OrderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _currentStatus = widget.order['orderStatus'] ?? 'received';
  }

  bool get _canCancel =>
      _currentStatus == 'pending' ||
      _currentStatus == 'received' ||
      _currentStatus == 'preparing';

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfigProvider>();
    final auth = context.read<AuthProvider>();
    
    final DateTime date = _parseDate(widget.order['createdAt']);
    
    Color statusColor;
    IconData statusIcon;
    
    switch (_currentStatus) {
      case 'received': statusColor = Colors.blue; statusIcon = Icons.receipt_long; break;
      case 'preparing': statusColor = Colors.orange; statusIcon = Icons.restaurant; break;
      case 'ready': statusColor = Colors.green; statusIcon = Icons.check_circle; break;
      case 'completed': statusColor = Colors.grey; statusIcon = Icons.done_all; break;
      case 'cancelled': statusColor = Colors.red; statusIcon = Icons.cancel; break;
      default: statusColor = Colors.grey; statusIcon = Icons.info_outline;
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Column(
          children: [
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(statusIcon, color: statusColor),
              ),
              title: Text('Commande #${widget.order['id'].toString().substring(0, widget.order['id'].toString().length > 5 ? 5 : widget.order['id'].toString().length).toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text('${widget.order['totalAmount']} FCFA • ${widget.order['orderType'] == 'dine_in' ? config.translate('pickup') : config.translate('delivery')}', style: TextStyle(color: Colors.grey.shade600)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                    child: Text(
                       _currentStatus == 'received' ? 'REÇUE' : 
                       _currentStatus == 'preparing' ? 'PRÉPARATION' : 
                       _currentStatus == 'ready' ? 'PRÊTE' : 
                       _currentStatus == 'cancelled' ? 'ANNULÉE' :
                       _currentStatus == 'completed' ? 'TERMINÉE' : 
                       _currentStatus == 'pending' ? 'EN ATTENTE' :
                       _currentStatus.toUpperCase(),
                      style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              trailing: Text(
                '${date.day}/${date.month}\n${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                textAlign: TextAlign.right,
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
              ),
              onTap: () {
                if (auth.restaurantId != null) {
                   Navigator.push(context, MaterialPageRoute(builder: (context) => OrderDetailScreen(orderId: widget.order['id'].toString(), restaurantId: auth.restaurantId!))).then((_) {
                     widget.onOrderChanged?.call();
                   });
                }
              },
            ),
            if (_currentStatus == 'completed')
              FutureBuilder<Map<String, dynamic>?>(
                future: ReviewApiService.getReviewByOrderId(auth.restaurantId ?? '', widget.order['id'].toString()),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const SizedBox.shrink();
                  
                  final review = snapshot.data;
                  final hasReview = review != null;
                  final ownerResponse = review?['ownerResponse'];

                  if (ownerResponse != null && ownerResponse != '') {
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.deepOrange.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.deepOrange.shade100),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.reply, size: 16, color: Colors.deepOrange),
                              SizedBox(width: 8),
                              Text(
                                'Réponse du restaurant',
                                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange, fontSize: 13),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            ownerResponse,
                            style: const TextStyle(color: Colors.black87),
                          ),
                        ],
                      ),
                    );
                  }

                  if (hasReview) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(
                          child: Text(
                            'Merci pour votre avis ! ⭐',
                            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    );
                  }

                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _showReviewDialog(context, widget.order['id'].toString(), auth.userEmail ?? 'Anonyme', auth.restaurantId),
                        icon: const Icon(Icons.star_rate_rounded, size: 18),
                        label: const Text('Noter la commande'),
                        style: OutlinedButton.styleFrom(foregroundColor: Colors.deepOrange, side: const BorderSide(color: Colors.deepOrange)),
                      ),
                    ),
                  );
                },
              ),
            if (_canCancel)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isCancelling ? null : () => _showCancelDialog(context, auth.restaurantId),
                    icon: _isCancelling
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red))
                        : const Icon(Icons.cancel_outlined, size: 18),
                    label: Text(_isCancelling ? 'Annulation...' : 'Annuler la commande'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showCancelDialog(BuildContext context, String? authRestaurantId) {
    // Prefer the restaurantId from the order data, fallback to auth
    final orderRestaurantId = widget.order['restaurantId'] as String?;
    final restaurantId = orderRestaurantId ?? authRestaurantId;
    
    if (restaurantId == null) return;
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Annuler la commande ?'),
        content: const Text('Voulez-vous vraiment annuler cette commande ? Cette action est irréversible.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Non, garder', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() => _isCancelling = true);
              try {
                await OrderApiService.cancelOrder(restaurantId, widget.order['id'].toString());
                if (mounted) {
                  setState(() {
                    _currentStatus = 'cancelled';
                    _isCancelling = false;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Commande annulée avec succès'), backgroundColor: Colors.red),
                  );
                  widget.onOrderChanged?.call();
                }
              } catch (e) {
                if (mounted) {
                  setState(() => _isCancelling = false);
                  String errorMessage = e.toString();
                  if (errorMessage.contains('Failed to cancel order:')) {
                    try {
                      final body = errorMessage.split('Failed to cancel order: ')[1];
                      final decoded = jsonDecode(body);
                      if (decoded['error'] != null) {
                        errorMessage = decoded['error'];
                      }
                    } catch (_) {}
                  }

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Erreur: $errorMessage'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Oui, annuler'),
          ),
        ],
      ),
    );
  }

  void _showReviewDialog(BuildContext context, String orderId, String userName, String? restaurantId) {
    double rating = 5;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Noter votre commande'),
        content: SizedBox(
          width: 300, 
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatefulBuilder(
                builder: (context, setState) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        return GestureDetector(
                          onTap: () => setState(() => rating = index + 1.0),
                          child: Icon(
                            index < rating ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: Colors.amber,
                            size: 36, // Slightly larger for better touch target
                          ),
                        );
                      }),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: commentController,
                decoration: const InputDecoration(hintText: 'Votre avis (optionnel)', border: OutlineInputBorder(), contentPadding: EdgeInsets.all(12)),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () {
              if (restaurantId == null) return;
              final auth = Provider.of<AuthProvider>(context, listen: false);
              ReviewService().addReview(
                restaurantId: restaurantId, 
                orderId: orderId, 
                rating: rating, 
                comment: commentController.text, 
                userName: userName.split('@').first,
                userId: auth.userId, // Pass the persistent ID
              );
              Navigator.pop(context);
              if (mounted) setState(() {}); // Refresh to hide button
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Merci pour votre avis !'), backgroundColor: Colors.green));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
            child: const Text('Envoyer'),
          ),
        ],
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

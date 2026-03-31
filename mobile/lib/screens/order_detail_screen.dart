import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/theme.dart';
import 'package:restaurant_mobile/services/payment_service.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';
import 'package:restaurant_mobile/services/order_api_service.dart';
import 'package:restaurant_mobile/services/ticket_api_service.dart';
import 'package:restaurant_mobile/models/order.dart' as model;
import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/services/review_api_service.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:restaurant_mobile/services/api_service.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  final String restaurantId;

  const OrderDetailScreen({super.key, required this.orderId, required this.restaurantId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  bool _isProcessing = false;
  final _paymentNumberController = TextEditingController();
  final _locationController = TextEditingController();

  @override
  void dispose() {
    _paymentNumberController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = context.read<AppConfigProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text('${config.translate('order_id')}${widget.orderId.substring(0, widget.orderId.length > 5 ? 5 : widget.orderId.length).toUpperCase()}'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<model.Order>(
              future: OrderApiService.getOrders(widget.restaurantId).then((orders) => orders.firstWhere((o) => o.id == widget.orderId)),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('${config.translate('error')}: ${snapshot.error}'));
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData) return Center(child: Text(config.translate('error')));

                return _buildOrderDetails(context, snapshot.data!.toMap(), config);
              },
            ),
    );
  }

  Widget _buildOrderDetails(BuildContext context, Map<String, dynamic> orderData, AppConfigProvider config) {
    final items = (orderData['items'] as List<dynamic>?) ?? [];
    final status = orderData['orderStatus'] ?? 'received';
    final paymentStatus = orderData['paymentStatus'] ?? 'pending';
    final total = orderData['totalAmount'] ?? 0;
    final userId = orderData['userId'] ?? '';
    final date = _parseDate(orderData['createdAt']);

    return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${config.translate('order_placed')} ${DateFormat('dd/MM/yyyy HH:mm').format(date)}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
                const SizedBox(height: 16),
                _buildStatusStepper(status, config),
                const SizedBox(height: 32),
                Text(
                  'Résumé de la commande',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                if (orderData['arrivalTime'] != null && orderData['arrivalTime'] != '')
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.deepOrange.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.deepOrange.shade100),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time, color: Colors.deepOrange, size: 20),
                        const SizedBox(width: 12),
                        Text(
                          'Arrivée prévue : ${orderData['arrivalTime']}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),
                ...items.map((item) => _buildOrderItem(item)).toList(),
                const Divider(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text('$total FCFA', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                  ],
                ),
                if (status == 'received' || status == 'pending' || status == 'preparing') ...[
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isProcessing ? null : () => _showCancelDialog(context),
                      icon: const Icon(Icons.cancel, color: Colors.red),
                      label: const Text('Annuler la commande', style: TextStyle(color: Colors.red)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                if (paymentStatus == 'pending') ...[
                  const Text('Détails du paiement', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _paymentNumberController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Numéro de paiement (Orange/Moov)',
                      hintText: 'ex: 70000000',
                      prefixIcon: Icon(Icons.phone_android, color: Colors.deepOrange),
                    ),
                  ),
                  if (orderData['orderType'] == 'delivery') ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Confirmer la localisation',
                        hintText: 'ex: Secteur 15, Ouaga 2000',
                        prefixIcon: Icon(Icons.location_on, color: Colors.deepOrange),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: _isProcessing ? null : () {
                        if (_paymentNumberController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Veuillez entrer votre numéro de paiement')),
                          );
                          return;
                        }
                        _handlePayment(total, userId, orderData['arrivalTime'], items, config);
                      },
                      child: _isProcessing 
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                        : const Text('Payer cette commande'),
                    ),
                  ),
                ] else if (status == 'received' || status == 'preparing')
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade100),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: Colors.blue),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Votre commande est en cours de préparation. Vous serez notifié dès qu\'elle sera prête.',
                            style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (status == 'ready')
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: () async {
                         try {
                           await OrderApiService.updateOrderStatus(widget.restaurantId, widget.orderId, 'completed');
                           if (mounted) setState(() {});
                         } catch (e) {
                           ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
                         }
                      },
                      child: const Text('Confirmer la réception'),
                    ),
                  )
                else if (status == 'cancelled')
                   Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.shade100),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.cancel, color: Colors.red),
                        SizedBox(width: 12),
                        Text(
                          'CETTE COMMANDE A ÉTÉ ANNULÉE',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                if (orderData['voiceNoteUrl'] != null) ...[
                  const SizedBox(height: 16),
                  _VoiceNotePlayer(
                    url: ApiService.buildImageUrl(orderData['voiceNoteUrl']),
                    label: 'Votre note vocale',
                  ),
                ],
                if (orderData['responseVoiceNoteUrl'] != null) ...[
                  const SizedBox(height: 16),
                  _VoiceNotePlayer(
                    url: ApiService.buildImageUrl(orderData['responseVoiceNoteUrl']),
                    label: 'Réponse du restaurant',
                    isResponse: true,
                  ),
                ],
                const SizedBox(height: 24),
                if (status == 'completed') _buildReviewSection(context, widget.restaurantId, widget.orderId),
                const SizedBox(height: 32),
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

  Future<void> _handlePayment(dynamic amount, String userId, dynamic arrivalTime, List<dynamic> items, AppConfigProvider config) async {
    setState(() => _isProcessing = true);
    try {
      final success = await PaymentService.launchUssdPayment('orange_money', amount.toDouble());
      if (success) {
        // In a real API-first app, the backend should ideally handle the update via webhook/callback 
        // after verifying the payment. Here we update via API for continuity.
        
        await OrderApiService.updateOrderStatus(widget.restaurantId, widget.orderId, 'received'); // Mark as paid/received
        
        // Backend usually handles ticket creation when order is paid
        // But for consistency with previous logic, we can call it if needed
        // await TicketApiService.createTicket(...);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${config.translate('success')} ${config.translate('order_placed')}'),
              backgroundColor: Colors.green,
            ),
          );
          setState(() {}); // Refresh UI
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${config.translate('error')}: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Widget _buildStatusStepper(String status, AppConfigProvider config) {
    if (status == 'cancelled') {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cancel, color: Colors.red, size: 20),
            SizedBox(width: 8),
            Text('COMMANDE ANNULÉE', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }

    final stages = ['received', 'preparing', 'ready', 'completed'];
    final stageLabels = [
      config.translate('received'), 
      config.translate('preparing'), 
      config.translate('ready'), 
      config.translate('completed')
    ];
    final currentIndex = stages.indexOf(status);

    return Row(
      children: List.generate(stages.length, (index) {
        final isActive = index <= currentIndex;
        final isLast = index == stages.length - 1;
        
        return Expanded(
          child: Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isActive ? Colors.deepOrange : Colors.grey.shade300,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isActive ? Icons.check : Icons.circle,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stageLabels[index],
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                      color: isActive ? Colors.deepOrange : Colors.grey,
                    ),
                  ),
                ],
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 16),
                    color: isActive && (index < currentIndex) ? Colors.deepOrange : Colors.grey.shade300,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  void _showCancelDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Annuler la commande ?'),
        content: const Text('Voulez-vous vraiment annuler cette commande ? Cette action est irréversible.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Non, garder', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _isProcessing = true);
              try {
                await OrderApiService.cancelOrder(widget.restaurantId, widget.orderId);
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Commande annulée avec succès'), backgroundColor: Colors.red),
                  );
                  setState(() {});
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Erreur lors de l\'annulation: $e'), backgroundColor: Colors.red),
                  );
                }
              } finally {
                if (mounted) setState(() => _isProcessing = false);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Oui, annuler'),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItem(Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                child: Text('${item['quantity']}x', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
              ),
              const SizedBox(width: 12),
              Text(item['name'] ?? 'Article', style: const TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
          Text('${(item['price'] ?? 0) * (item['quantity'] ?? 1)} FCFA'),
        ],
      ),
    );
  }

  Widget _buildReviewSection(BuildContext context, String restaurantId, String orderId) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: ReviewApiService.getReviewByOrderId(restaurantId, orderId),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null) return const SizedBox.shrink();
        
        final review = snapshot.data!;
        final response = review['ownerResponse'];
        final rating = (review['rating'] ?? 0).toDouble();

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Votre avis', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Row(
                    children: List.generate(5, (index) {
                      return Icon(
                        index < rating ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: Colors.amber,
                        size: 20,
                      );
                    }),
                  ),
                ],
              ),
              if (review['comment'] != null && review['comment'] != '') ...[
                const SizedBox(height: 8),
                Text(
                  review['comment'],
                  style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.black87),
                ),
              ],
              if (response != null && response != '') ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.deepOrange.shade50,
                    borderRadius: BorderRadius.circular(8),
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
                        response,
                        style: const TextStyle(color: Colors.black87),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
// ───────────────────────────────────────────────────────────────────────────
// Colle ce bloc À LA FIN de order_detail_screen.dart (après la dernière })
// ───────────────────────────────────────────────────────────────────────────

class _VoiceNotePlayer extends StatefulWidget {
  final String url;
  final String label;
  final bool isResponse;

  const _VoiceNotePlayer({
    required this.url,
    required this.label,
    this.isResponse = false,
  });

  @override
  State<_VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<_VoiceNotePlayer> {
  final AudioPlayer _player = AudioPlayer();
  PlayerState _state = PlayerState.stopped;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _state = s);
    });
    _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = _state == PlayerState.playing;
    final color = widget.isResponse ? Colors.blue : Colors.deepOrange;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                widget.isResponse ? Icons.headset_mic : Icons.mic,
                size: 16,
                color: color,
              ),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          Row(
            children: [
              IconButton(
                icon: Icon(
                  isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                  color: color,
                  size: 36,
                ),
                onPressed: () {
                  if (isPlaying) {
                    _player.pause();
                  } else {
                    _player.play(UrlSource(widget.url));
                  }
                },
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Slider(
                      value: _duration.inMilliseconds > 0
                          ? _position.inMilliseconds
                              .toDouble()
                              .clamp(0.0, _duration.inMilliseconds.toDouble())
                          : 0.0,
                      max: _duration.inMilliseconds > 0
                          ? _duration.inMilliseconds.toDouble()
                          : 1.0,
                      activeColor: color,
                      inactiveColor: color.withOpacity(0.2),
                      onChanged: (v) =>
                          _player.seek(Duration(milliseconds: v.toInt())),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_fmt(_position),
                              style: TextStyle(fontSize: 11, color: color)),
                          Text(_fmt(_duration),
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
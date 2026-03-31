import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/providers/cart_provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';
import 'package:restaurant_mobile/models/order.dart' as model;
import 'package:restaurant_mobile/services/payment_service.dart';
import 'package:restaurant_mobile/services/order_api_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  String _orderType = 'dine_in'; 
  String _paymentMethod = 'orange_money'; // Default
  DateTime? _arrivalDateTime;
  final _locationController = TextEditingController();
  final _paymentNumberController = TextEditingController();
  bool _isSubmitting = false;
  
  // Voice Note State
  final _audioRecorder = Record();
  final _audioPlayer = AudioPlayer();
  String? _audioPath;
  bool _isRecording = false;
  bool _isPlaying = false;

  @override
  void dispose() {
    _locationController.dispose();
    _paymentNumberController.dispose();
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        final dir = await getTemporaryDirectory();
        final path = '${dir.path}/voice_note_${DateTime.now().millisecondsSinceEpoch}.m4a';
        
        await _audioRecorder.start(path: path);
        setState(() {
          _isRecording = true;
          _audioPath = null;
        });
      }
    } catch (e) {
      debugPrint('Error starting recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    try {
      final path = await _audioRecorder.stop();
      setState(() {
        _isRecording = false;
        _audioPath = path;
      });
    } catch (e) {
      debugPrint('Error stopping recording: $e');
    }
  }

  Future<void> _playRecording() async {
    if (_audioPath == null) return;
    try {
      await _audioPlayer.play(DeviceFileSource(_audioPath!));
      setState(() => _isPlaying = true);
      _audioPlayer.onPlayerComplete.listen((event) {
        if (mounted) setState(() => _isPlaying = false);
      });
    } catch (e) {
      debugPrint('Error playing recording: $e');
    }
  }

  void _deleteRecording() {
    setState(() {
      _audioPath = null;
      _isPlaying = false;
    });
  }

  bool _isLoadingLocation = false;

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      bool serviceEnabled;
      LocationPermission permission;

      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw 'Les services de localisation sont désactivés.';
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw 'Les permissions de localisation sont refusées';
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        throw 'Les permissions de localisation sont définitivement refusées.';
      }

      final position = await Geolocator.getCurrentPosition(
        timeLimit: const Duration(seconds: 10),
      );
      
      try {
        final placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          final address = '${place.street ?? ''} ${place.subLocality ?? ''} ${place.locality ?? ''}'.trim();
          _locationController.text = address.isNotEmpty ? address : '${position.latitude}, ${position.longitude}';
        } else {
           _locationController.text = '${position.latitude}, ${position.longitude}';
        }
      } catch (e) {
        _locationController.text = '${position.latitude}, ${position.longitude}';
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final auth = context.read<AuthProvider>();
    final config = context.read<AppConfigProvider>(); // Added

    return Scaffold(
      appBar: AppBar(
        title: Text(config.translate('cart')), // Localized
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: cart.items.isEmpty
          ? _buildEmptyCart(config) // Localized
          : SingleChildScrollView(
              child: Column(
                children: [
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: cart.items.length,
                    itemBuilder: (context, index) {
                      final cartItem = cart.items.values.toList()[index];
                      return ListTile(
                        title: Text(cartItem.item.name),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${cartItem.item.price} ${config.translate('currency')} x ${cartItem.quantity}'),
                            if (cartItem.selectedOptions.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '+ ${cartItem.selectedOptions.map((o) => o.name).join(', ')}',
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontStyle: FontStyle.italic),
                                ),
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () => cart.decrementQuantity(cartItem.item.id),
                            ),
                            Text('${cartItem.quantity}'),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () => cart.addItem(cartItem.item),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  _buildOrderSummary(cart, auth, config),
                ],
              ),
            ),
    );
  }

  Widget _buildEmptyCart(AppConfigProvider config) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(config.translate('empty_cart')),
        ],
      ),
    );
  }

  Widget _buildOrderSummary(CartProvider cart, AuthProvider auth, AppConfigProvider config) {
    return Container(
      padding: const EdgeInsets.all(24),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Date et heure d\'arrivée:', style: TextStyle(fontWeight: FontWeight.bold)),
              TextButton.icon(
                icon: const Icon(Icons.calendar_today, color: Colors.deepOrange),
                label: Text(
                  _arrivalDateTime != null 
                    ? '${_arrivalDateTime!.day}/${_arrivalDateTime!.month} à ${_arrivalDateTime!.hour}:${_arrivalDateTime!.minute.toString().padLeft(2, '0')}'
                    : 'Sélectionner',
                  style: const TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.bold),
                ),
                onPressed: () async {
                  final now = DateTime.now();
                  final date = await showDatePicker(
                    context: context,
                    initialDate: now,
                    firstDate: now, // Ensure cannot pick dates before today
                    lastDate: now.add(const Duration(days: 30)),
                  );
                  if (date != null && context.mounted) {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                    );
                    
                    if (time != null && context.mounted) {
                      final selectedDateTime = DateTime(
                        date.year,
                        date.month,
                        date.day,
                        time.hour,
                        time.minute,
                      );

                      if (selectedDateTime.isBefore(DateTime.now())) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Veuillez sélectionner une heure ultérieure à maintenant'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      } else {
                        setState(() => _arrivalDateTime = selectedDateTime);
                      }
                    }
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Type de commande:', style: TextStyle(fontWeight: FontWeight.bold)),
              DropdownButton<String>(
                value: _orderType,
                items: const [
                  DropdownMenuItem(value: 'dine_in', child: Text('Sur place')),
                  DropdownMenuItem(value: 'takeaway', child: Text('À emporter')),
                  DropdownMenuItem(value: 'delivery', child: Text('Livraison')),
                ],
                onChanged: (val) => setState(() => _orderType = val!),
              ),
            ],
          ),
          if (_orderType == 'delivery') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _locationController,
                    decoration: const InputDecoration(
                      labelText: 'Localisation pour la livraison',
                      hintText: 'ex: Derrière la mosquée, Secteur 20',
                      prefixIcon: Icon(Icons.location_on, color: Colors.deepOrange),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _isLoadingLocation ? null : _getCurrentLocation,
                  icon: _isLoadingLocation 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
                    : const Icon(Icons.my_location, color: Colors.deepOrange),
                  tooltip: 'Utiliser ma position actuelle',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.privacy_tip_outlined, size: 16, color: Colors.blue),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Pour votre vie privée, utilisez des points de repère. La position précise sera effacée 1h après préparation.',
                      style: TextStyle(fontSize: 11, color: Colors.blue),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _paymentNumberController,
            keyboardType: TextInputType.text,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Numéro de paiement',
              hintText: 'ex: 70000000',
              prefixIcon: Icon(Icons.phone_android, color: Colors.deepOrange),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Paiement:', style: TextStyle(fontWeight: FontWeight.bold)),
              DropdownButton<String>(
                value: _paymentMethod,
                items: const [
                  DropdownMenuItem(value: 'orange_money', child: Text('Orange Money')),
                  DropdownMenuItem(value: 'moov_money', child: Text('Moov Money')),
                ],
                onChanged: (val) => setState(() => _paymentMethod = val!),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildVoiceNoteSection(config),
          const Divider(),
          if (cart.discountAmount > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Sous-total', style: TextStyle(color: Colors.grey, fontSize: 16)),
                Text('${cart.subtotal} ${config.translate('currency')}', style: const TextStyle(color: Colors.grey, fontSize: 16)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Réduction', style: TextStyle(color: Colors.green, fontSize: 16)),
                Text('-${cart.discountAmount} ${config.translate('currency')}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            const Divider(),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text('${cart.totalAmount} ${config.translate('currency')}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepOrange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _isSubmitting ? null : () async {
                if (auth.restaurantId == null) return;
                
                // Validate Restaurant Status first
                final isValid = await context.read<CartProvider>().validateRestaurantStatus(auth.restaurantId!);
                if (!isValid) {
                    if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Ce restaurant est actuellement indisponible.')),
                        );
                    }
                    return;
                }

                if (_arrivalDateTime == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Veuillez sélectionner une date et heure d\'arrivée')),
                  );
                  return;
                }
                if (_paymentNumberController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(config.translate('payment_number'))),
                  );
                  return;
                }
                if (_orderType == 'delivery' && _locationController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(config.translate('confirm_location'))),
                  );
                  return;
                }
                _placeOrder(cart, auth, config);
              },
              child: _isSubmitting ? const CircularProgressIndicator(color: Colors.white) : Text(config.translate('order_now')),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _placeOrder(CartProvider cart, AuthProvider auth, AppConfigProvider config) async {
    setState(() => _isSubmitting = true);
    try {
      final restaurantId = auth.restaurantId;
      if (restaurantId == null) throw "Erreur: Impossible de récupérer l'ID du restaurant";

      final arrivalTimeStr = _arrivalDateTime != null
        ? '${_arrivalDateTime!.day}/${_arrivalDateTime!.month}/${_arrivalDateTime!.year} à ${_arrivalDateTime!.hour}:${_arrivalDateTime!.minute.toString().padLeft(2, '0')}'
        : "";
      
      // 0. Upload Voice Note if exists
      String? voiceUrl;
      if (_audioPath != null) {
        try {
          voiceUrl = await OrderApiService.uploadVoiceNote(restaurantId, _audioPath!);
        } catch (e) {
          debugPrint('Voice upload failed: $e');
        }
      }

      final order = model.Order(
        id: '', 
        userId: auth.userId ?? 'guest',
        items: cart.items.values.toList(),
        totalAmount: cart.totalAmount,
        discountTotal: cart.discountAmount,
        status: 'pending',
        paymentStatus: 'paid',
        type: _orderType,
        arrivalTime: arrivalTimeStr,
        location: _orderType == 'delivery' ? _locationController.text : null,
        paymentNumber: _paymentNumberController.text,
        customerName: auth.displayName,
        customerPhone: _paymentNumberController.text,
        createdAt: DateTime.now(),
        voiceNoteUrl: voiceUrl,
      );

      // Launch USSD Payment Simulation
      final success = await PaymentService.launchUssdPayment(_paymentMethod, cart.totalAmount);

      if (success) {
        await OrderApiService.createOrder(restaurantId, order.toSpringMap());
        cart.clear();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${config.translate('success')} ${config.translate('order_placed')}'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } else {
        throw config.translate('error');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _buildVoiceNoteSection(AppConfigProvider config) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(
            children: [
              Icon(Icons.mic, color: Colors.deepOrange, size: 20),
              const SizedBox(width: 8),
              const Text('Note Vocale (Facultatif)', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          if (_audioPath == null && !_isRecording)
            ElevatedButton.icon(
              onPressed: _startRecording,
              icon: const Icon(Icons.mic),
              label: const Text('Enregistrer un vocal'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.deepOrange,
                side: const BorderSide(color: Colors.deepOrange),
              ),
            )
          else if (_isRecording)
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: _stopRecording,
                  icon: const Icon(Icons.stop),
                  label: const Text('Arrêter'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                ),
                const SizedBox(width: 16),
                const Text('Enregistrement...', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ],
            )
          else
            Row(
              children: [
                IconButton(
                  onPressed: _isPlaying ? null : _playRecording,
                  icon: Icon(_isPlaying ? Icons.pause_circle : Icons.play_circle, color: Colors.deepOrange, size: 36),
                ),
                const Expanded(child: Text('Vocal prêt', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
                IconButton(
                  onPressed: _deleteRecording,
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                ),
              ],
            ),
          const SizedBox(height: 4),
          const Text('Expliquez votre commande si besoin.', style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: Colors.grey)),
        ],
      ),
    );
  }

}

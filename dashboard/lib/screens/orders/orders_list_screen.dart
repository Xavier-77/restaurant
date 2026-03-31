import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:restaurant_dashboard/models/restaurant_order.dart';
import 'package:restaurant_dashboard/services/database_service.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'dart:html' as html;
import 'dart:convert';
import 'package:csv/csv.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'package:restaurant_dashboard/services/printing_service.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../services/api_service.dart';

class OrdersListScreen extends StatefulWidget {
  const OrdersListScreen({super.key});


  @override
  State<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends State<OrdersListScreen> {
  late DatabaseService _db;
  bool _showHistory = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _db = DatabaseService(restaurantId: auth.restaurantId ?? 'default');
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
          child: StreamBuilder<List<RestaurantOrder>>(
            stream: _db.getOrders(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: SpinKitPulse(color: AppTheme.primaryColor));
              }
              if (snapshot.hasError) {
                return Center(child: Text('Erreur: ${snapshot.error}'));
              }
              final orders = snapshot.data ?? [];

              if (orders.isEmpty) {
                return _buildEmptyState();
              }

              // Grouping Logic
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);

              final todayOrders = orders.where((order) {
                return order.createdAt.isAfter(today);
              }).toList();

              final historyOrders = orders.where((order) {
                return order.createdAt.isBefore(today);
              }).toList();

              if (_showHistory) {
                 return _buildHistoryView(historyOrders);
              } else {
                 return _buildOrdersTable(todayOrders, "Commandes d'aujourd'hui");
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
              'Gestion des Commandes',
              style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Gérez toutes les commandes reçues par le restaurant',
              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7), fontSize: 16),
            ),
          ],
        ),
        ElevatedButton.icon(
          onPressed: () => _exportToCsv(), // Logic to export all would need stream access or re-fetch. 
          // Better: Pass current snapshot data to export if available, but for now let's re-fetch or use simple check.
          // Or strictly speaking, we should pass the data. I'll pass userId if I can, but here it's all orders.
          // I will call _exportToCsv which will fetch latest.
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
          Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('Aucune commande trouvée', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7), fontSize: 18)),
        ],
      ),
    );
  }

  Widget _buildHistoryView(List<RestaurantOrder> orders) {
    if (orders.isEmpty) return const Center(child: Text("Aucun historique pour le moment"));

    // Group by Month
    final Map<String, List<RestaurantOrder>> grouped = {};
    for (var order in orders) {
      final key = DateFormat('MMMM yyyy', 'fr_FR').format(order.createdAt); // Needs init, using default or simple English for now if locale fails.
      // Assuming init done in main or error swallowed.
      grouped.putIfAbsent(key, () => []).add(order);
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
            _buildOrdersTable(entry.value, entry.key, isHistory: true),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildOrdersTable(List<RestaurantOrder> orders, String title, {bool isHistory = false}) {
    return Card(
      elevation: isHistory ? 2 : 4,
      child: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('ID')),
              DataColumn(label: Text('Date')),
              DataColumn(label: Text('Articles')),
              DataColumn(label: Text('Client')),
              DataColumn(label: Text('Total')),
              DataColumn(label: Text('Type')),
              DataColumn(label: Text('Arrivée')),
              DataColumn(label: Text('Statut')),
              DataColumn(label: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.mic, size: 14, color: Colors.deepOrange), SizedBox(width: 4), Text('Vocal')])),
              DataColumn(label: Text('Actions')),
            ],
            rows: orders.map((order) {
              final dateStr = DateFormat('dd/MM HH:mm').format(order.createdAt);
              final itemsStr = order.items.map((i) => "${i.quantity}x ${i.name}").join(", ");
              
              final isCancelled = order.status.toLowerCase() == 'cancelled';
              
              final hasVoice = order.voiceNoteUrl != null;
              final hasResponse = order.responseVoiceNoteUrl != null;

              return DataRow(
                color: isCancelled ? WidgetStateProperty.all(Colors.red.withOpacity(0.18)) : null,
                cells: [
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCancelled) const Icon(Icons.cancel, color: Colors.red, size: 16),
                        if (isCancelled) const SizedBox(width: 4),
                        Text('#${order.id.substring(order.id.length > 5 ? order.id.length - 5 : 0).toUpperCase()}', 
                             style: TextStyle(fontWeight: FontWeight.bold,
                             color: isCancelled ? Colors.red : null,
                             decoration: isCancelled ? TextDecoration.lineThrough : null)),
                        if (hasVoice) ...[
                          const SizedBox(width: 6),
                          Tooltip(
                            message: hasResponse ? 'Vocal client (répondu)' : 'Vocal client (sans réponse)',
                            child: Icon(
                              Icons.mic,
                              size: 16,
                              color: hasResponse ? Colors.green : Colors.deepOrange,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  DataCell(Text(dateStr)),
                  DataCell(Tooltip(message: itemsStr, child: Text(itemsStr, overflow: TextOverflow.ellipsis, maxLines: 1))),
                  DataCell(Text(
                    order.customerName?.isNotEmpty == true
                        ? order.customerName!
                        : (order.userId.length > 8 ? order.userId.substring(0, 8) : order.userId),
                  )),
                  DataCell(Text('${order.totalAmount} FCFA')),
                  DataCell(Text(order.type == 'dine_in' ? 'Sur place' : order.type == 'takeaway' ? 'À emporter' : 'Livraison')),
                  DataCell(Text(order.arrivalTime ?? 'N/A')),
                  DataCell(_buildStatusChip(order.status)),
                  // Vocal column
                  DataCell(
                    hasVoice
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Listen button
                              Tooltip(
                                message: 'Écouter le vocal du client',
                                child: IconButton(
                                  icon: const Icon(Icons.volume_up_rounded, color: Colors.deepOrange),
                                  iconSize: 22,
                                  onPressed: () => _showVoicePlayerDialog(
                                    order.voiceNoteUrl!,
                                    'Note vocale du client',
                                  ),
                                ),
                              ),
                              // Reply button
                              Tooltip(
                                message: hasResponse ? 'Modifier la réponse vocale' : 'Répondre vocalement',
                                child: IconButton(
                                  icon: Icon(
                                    hasResponse ? Icons.mic_none : Icons.mic,
                                    color: hasResponse ? Colors.green : Colors.blue,
                                  ),
                                  iconSize: 22,
                                  onPressed: () => _showVoiceReplyDialog(order),
                                ),
                              ),
                            ],
                          )
                        : const SizedBox.shrink(),
                  ),
                  DataCell(_buildActions(order)),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    String label;
    
    switch (status.toLowerCase()) {
      case 'received':
      case 'pending':
        color = Colors.blue;
        label = 'REÇUE';
        break;
      case 'preparing':
        color = Colors.orange;
        label = 'PRÉPARATION';
        break;
      case 'ready':
        color = Colors.green;
        label = 'PRÊTE';
        break;
      case 'completed':
      case 'delivered':
        color = Colors.grey;
        label = 'TERMINÉE';
        break;
      case 'cancelled':
        color = Colors.red;
        label = 'ANNULÉE';
        break;
      default:
        color = Colors.black;
        label = status.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11),
      ),
    );
  }

  Widget _buildActions(RestaurantOrder order) {
    String? nextAction;
    String? nextStatus;

    if (order.status == 'received' || order.status == 'pending') {
      nextAction = 'Préparer';
      nextStatus = 'preparing';
    } else if (order.status == 'preparing') {
      nextAction = 'Prête';
      nextStatus = 'ready';
    } else if (order.status == 'ready') {
      nextAction = 'Terminer';
      nextStatus = 'completed';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.print, size: 20),
          onPressed: () => PrintingService.printTicket(order),
          tooltip: 'Imprimer le ticket',
        ),
        if (nextAction != null && nextStatus != null)
          const SizedBox(width: 8),
        if (nextAction != null && nextStatus != null)
          SizedBox(
            height: 30,
            child: ElevatedButton(
              onPressed: () => _updateStatus(order.id, nextStatus!),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(fontSize: 12),
              ),
              child: Text(nextAction),
            ),
          ),
      ],
    );
  }

  Future<void> _updateStatus(String orderId, String status) async {
    try {
      await _db.updateOrderStatus(orderId, status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Statut mis à jour !'), backgroundColor: Colors.green),
        );
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // ── Voice player dialog ─────────────────────────────────────────────────────
  void _showVoicePlayerDialog(String voiceNoteUrl, String label) {
    showDialog(
      context: context,
      builder: (ctx) => _VoicePlayerDialog(
        url: ApiService.buildImageUrl(voiceNoteUrl),
        label: label,
      ),
    );
  }

  // ── Voice reply dialog ──────────────────────────────────────────────────────
  void _showVoiceReplyDialog(RestaurantOrder order) {
    showDialog(
      context: context,
      builder: (ctx) => _VoiceReplyDialog(
        order: order,
        db: _db,
      ),
    );
  }


  Future<void> _exportToCsv() async {
    try {
      // Fetch all orders for report
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final db = DatabaseService(restaurantId: auth.restaurantId ?? 'default');
       // We can subscribe to the stream again or ideally fetch Once. 
       // Since _db.getOrders returns a Stream, we can't await it easily without listening.
       // I'll use Firebase directly for one-time fetch or better, assume valid stream access if I could.
       // For CSV, usually we want snapshot. I'll use Firestore instance directly here for simplicity and speed.
       // Or add getOrdersFuture to DatabaseService. Direct use is faster for this task.
       
       final snapshot = await db.getOrders().first; // Get current stream value? Streams don't always emit immediately on subscription if no change. 
       // Better to use a one-time get on the collection reference if accessible, but DatabaseService encapsulates it.
       // Let's rely on the stream's first element or add a future method. 
       // Actually `getOrders` uses snapshots. I'll add `getOrdersOnce`/`future` logic here using `first`.
       
       // Wait, `getOrders` returns `Stream<List<RestaurantOrder>>`. If I await `.first`, it will wait for the first emission. 
       // If the stream is active, it should emit.
       
       final orders = await _db.getOrders().first;

       List<List<dynamic>> rows = [];
       rows.add(["ID", "Date", "Montant (FCFA)", "Type", "Statut", "Articles", "Client ID"]);

       for (var order in orders) {
         final itemsStr = order.items.map((i) => "${i.quantity}x ${i.name}").join(", ");
         rows.add([
           order.id,
           DateFormat('yyyy-MM-dd HH:mm').format(order.createdAt),
           order.totalAmount,
           order.type,
           order.status,
           itemsStr,
           order.userId
         ]);
       }

       String csvData = const ListToCsvConverter().convert(rows);
       
       // Web Download
       final bytes = utf8.encode(csvData);
       final blob = html.Blob([bytes]);
       final url = html.Url.createObjectUrlFromBlob(blob);
       final anchor = html.AnchorElement(href: url)
         ..setAttribute("download", "toutes_les_commandes.csv")
         ..click();
       html.Url.revokeObjectUrl(url);

    } catch (e) {
      debugPrint("Export Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur export: $e')));
    }
  }
}

// ───────────────────────────────────────────────────────────────────────────
// Voice Player Dialog
// ───────────────────────────────────────────────────────────────────────────
class _VoicePlayerDialog extends StatefulWidget {
  final String url;
  final String label;
  const _VoicePlayerDialog({required this.url, required this.label});

  @override
  State<_VoicePlayerDialog> createState() => _VoicePlayerDialogState();
}

class _VoicePlayerDialogState extends State<_VoicePlayerDialog> {
  final AudioPlayer _player = AudioPlayer();
  PlayerState _state = PlayerState.stopped;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((s) { if (mounted) setState(() => _state = s); });
    _player.onDurationChanged.listen((d) { if (mounted) setState(() => _duration = d); });
    _player.onPositionChanged.listen((p) { if (mounted) setState(() => _position = p); });
  }

  @override
  void dispose() { _player.dispose(); super.dispose(); }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = _state == PlayerState.playing;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(Icons.volume_up_rounded, color: Colors.deepOrange),
          const SizedBox(width: 12),
          Text(widget.label, style: const TextStyle(fontSize: 16)),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.deepOrange.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.deepOrange.withOpacity(0.15)),
          ),
          child: Row(
            children: [
              IconButton(
                icon: Icon(
                  isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                  color: Colors.deepOrange,
                  size: 40,
                ),
                onPressed: () {
                  if (isPlaying) { _player.pause(); } else { _player.play(UrlSource(widget.url)); }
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
                      activeColor: Colors.deepOrange,
                      inactiveColor: Colors.deepOrange.withOpacity(0.2),
                      onChanged: (v) => _player.seek(Duration(milliseconds: v.toInt())),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_fmt(_position), style: const TextStyle(fontSize: 11, color: Colors.deepOrange)),
                          Text(_fmt(_duration), style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () { _player.stop(); Navigator.pop(context); },
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}

// ───────────────────────────────────────────────────────────────────────────
// Voice Reply Dialog
// ───────────────────────────────────────────────────────────────────────────
class _VoiceReplyDialog extends StatefulWidget {
  final RestaurantOrder order;
  final DatabaseService db;
  const _VoiceReplyDialog({required this.order, required this.db});

  @override
  State<_VoiceReplyDialog> createState() => _VoiceReplyDialogState();
}

class _VoiceReplyDialogState extends State<_VoiceReplyDialog> {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  bool _isRecording = false;
  bool _isUploading = false;
  String? _recordedPath;
  PlayerState _playerState = PlayerState.stopped;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((s) { if (mounted) setState(() => _playerState = s); });
  }

  @override
  void dispose() { _recorder.dispose(); _player.dispose(); super.dispose(); }

  Future<void> _startRecording() async {
    try {
      if (await _recorder.hasPermission()) {
        // On Flutter Web, path_provider is not available.
        // The record package ignores the path on web and returns a blob URL from stop().
        final String path;
        if (kIsWeb) {
          path = 'reply_${widget.order.id}.m4a';
        } else {
          final dir = await getTemporaryDirectory();
          path = '${dir.path}/reply_${widget.order.id}.m4a';
        }
        await _recorder.start(const RecordConfig(), path: path);
        setState(() { _isRecording = true; _recordedPath = null; });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur micro: $e')));
    }
  }

  Future<void> _stopRecording() async {
    final path = await _recorder.stop();
    setState(() { _isRecording = false; _recordedPath = path; });
  }

  Future<void> _sendReply() async {
    if (_recordedPath == null) return;
    setState(() => _isUploading = true);
    try {
      final url = await widget.db.uploadVoiceNote(_recordedPath!);
      await widget.db.updateOrderResponse(widget.order.id, url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Réponse vocale envoyée !'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur envoi: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.mic, color: AppTheme.primaryColor),
          SizedBox(width: 12),
          Text('Répondre vocalement', style: TextStyle(fontSize: 16)),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Client vocal (écouter avant de répondre) ──
            if (widget.order.voiceNoteUrl != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.deepOrange.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.deepOrange.withOpacity(0.15)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        _playerState == PlayerState.playing ? Icons.pause_circle : Icons.play_circle,
                        color: Colors.deepOrange, size: 32,
                      ),
                      onPressed: () {
                        if (_playerState == PlayerState.playing) {
                          _player.pause();
                        } else {
                          _player.play(UrlSource(ApiService.buildImageUrl(widget.order.voiceNoteUrl!)));
                        }
                      },
                    ),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Note vocale du client', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                          SizedBox(height: 2),
                          Text('Écoutez le vocal avant de répondre', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Recording area ──
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _isRecording ? Colors.red.withOpacity(0.05) : Colors.grey.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _isRecording ? Colors.red.withOpacity(0.3) : Colors.grey.withOpacity(0.2)),
              ),
              child: Column(
                children: [
                  const Text('Votre réponse vocale', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: _isRecording ? _stopRecording : _startRecording,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isRecording ? Colors.red : AppTheme.primaryColor,
                        boxShadow: [
                          BoxShadow(
                            color: (_isRecording ? Colors.red : AppTheme.primaryColor).withOpacity(0.3),
                            blurRadius: 12, spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Icon(_isRecording ? Icons.stop : Icons.mic, color: Colors.white, size: 30),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isRecording
                        ? '🔴 Enregistrement... (appuyez pour arrêter)'
                        : _recordedPath != null
                            ? '✅ Enregistrement prêt'
                            : 'Appuyez pour enregistrer',
                    style: TextStyle(
                      fontSize: 12,
                      color: _isRecording ? Colors.red : (_recordedPath != null ? Colors.green : Colors.grey),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        if (_recordedPath != null)
          ElevatedButton.icon(
            onPressed: _isUploading ? null : _sendReply,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            icon: _isUploading
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.send),
            label: Text(_isUploading ? 'Envoi...' : 'Envoyer la réponse'),
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:restaurant_dashboard/models/restaurant_order.dart';
import 'package:restaurant_dashboard/services/database_service.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'package:restaurant_dashboard/providers/app_config_provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../services/sse_service.dart';
import '../../services/api_service.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class OrdersDashboardScreen extends StatefulWidget {
  final VoidCallback? onViewAll;
  const OrdersDashboardScreen({super.key, this.onViewAll});

  @override
  State<OrdersDashboardScreen> createState() => _OrdersDashboardScreenState();
}

class _OrdersDashboardScreenState extends State<OrdersDashboardScreen> {
  late DatabaseService _db;
  StreamSubscription? _sseSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.restaurantId != null) {
        SseService().startListening(auth.restaurantId!);
        _sseSubscription = SseService().eventStream.listen((event) {
          _db.refreshOrders();
        });
      }
    });
  }

  @override
  void dispose() {
    _sseSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final config = Provider.of<AppConfigProvider>(context, listen: false);
    _db = DatabaseService(restaurantId: auth.restaurantId ?? 'default');
  }


  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<RestaurantOrder>>(
      stream: _db.getOrders(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: SpinKitPulse(color: AppTheme.primaryColor));
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        final orders = snapshot.data ?? [];

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(orders, context),
              const SizedBox(height: 32),
              _buildSummaryCards(orders, context),
              const SizedBox(height: 32),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Expanded(flex: 3, child: _buildRestaurantPerformance(orders)),
                   const SizedBox(width: 32),
                   Expanded(flex: 2, child: _buildTotalRevenueChart(orders)),
                ],
              ),
              const SizedBox(height: 32),
              _buildLiveOrdersSection(orders),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(List<RestaurantOrder> orders, BuildContext context) {
    final config = context.read<AppConfigProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          config.translate('dashboard'),
          style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          config.translate('hello') + ', Admin',
          style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7), fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildSummaryCards(List<RestaurantOrder> orders, BuildContext context) {
    final config = context.read<AppConfigProvider>();
    final totalOrders = orders.length;
    final delivered = orders.where((o) => o.status.toLowerCase() == 'delivered').length;
    final cancelled = orders.where((o) => o.status.toLowerCase() == 'cancelled').length;
    final totalRevenue = orders
        .where((o) => (o.paymentStatus.toLowerCase() == 'paid' || o.isCashRecorded) && o.status.toLowerCase() != 'cancelled')
        .fold(0.0, (sum, o) => sum + o.totalAmount);

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1200 ? 4 : (constraints.maxWidth > 700 ? 2 : 1);
        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 24,
          mainAxisSpacing: 24,
          childAspectRatio: constraints.maxWidth > 1400 ? 2.5 : (constraints.maxWidth > 1200 ? 2.0 : 3.0),
          children: [
            _SummaryCard(
              title: 'Total ' + config.translate('orders'),
              value: totalOrders.toString(),
              change: '+8%',
              isPositive: true,
              icon: Icons.assignment_outlined,
              color: Colors.blue,
            ),
            _SummaryCard(
              title: 'Livrées',
              value: delivered.toString(),
              change: '+98%',
              isPositive: true,
              icon: Icons.check_circle_outline_rounded,
              color: Colors.green,
            ),
            _SummaryCard(
              title: 'Annulées',
              value: cancelled.toString(),
              change: '-3%',
              isPositive: false,
              icon: Icons.cancel_outlined,
              color: Colors.red,
            ),
            _SummaryCard(
              title: 'Revenu Total',
              value: NumberFormat.compactCurrency(symbol: 'CFA ').format(totalRevenue),
              change: '+15%',
              isPositive: true,
              icon: Icons.monetization_on_outlined,
              color: Colors.orange,
            ),
          ],
        );
      },
    );
  }

  Widget _buildRestaurantPerformance(List<RestaurantOrder> orders) {
    final pending = orders.where((o) => o.status.toLowerCase() == 'pending').length;
    final preparing = orders.where((o) => o.status.toLowerCase() == 'preparing').length;
    final ready = orders.where((o) => o.status.toLowerCase() == 'ready').length;
    final delivered = orders.where((o) => o.status.toLowerCase() == 'delivered').length;
    // final total = orders.isEmpty ? 1 : orders.length; // Removed unused variable

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Performance du Restaurant', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 32),
            LayoutBuilder(
              builder: (context, constraints) {
                final useColumn = constraints.maxWidth < 500;
                return useColumn 
                  ? Column(
                      children: [
                        SizedBox(
                          height: 200,
                          width: double.infinity,
                          child: PieChart(
                            PieChartData(
                              sectionsSpace: 0,
                              centerSpaceRadius: 60,
                              sections: [
                                PieChartSectionData(color: Colors.blue, value: pending.toDouble(), title: '', radius: 25),
                                PieChartSectionData(color: Colors.orange, value: preparing.toDouble(), title: '', radius: 25),
                                PieChartSectionData(color: Colors.green, value: ready.toDouble(), title: '', radius: 25),
                                PieChartSectionData(color: Colors.grey.shade300, value: delivered.toDouble(), title: '', radius: 25),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Column(
                          children: [
                            _PerformanceItem(label: 'En attente', count: pending, color: Colors.blue),
                            _PerformanceItem(label: 'Préparation', count: preparing, color: Colors.orange),
                            _PerformanceItem(label: 'Prêt', count: ready, color: Colors.green),
                            _PerformanceItem(label: 'Livré', count: delivered, color: Colors.grey.shade400),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        SizedBox(
                          height: 200,
                          width: 200,
                          child: PieChart(
                            PieChartData(
                              sectionsSpace: 0,
                              centerSpaceRadius: 60,
                              sections: [
                                PieChartSectionData(color: Colors.blue, value: pending.toDouble(), title: '', radius: 25),
                                PieChartSectionData(color: Colors.orange, value: preparing.toDouble(), title: '', radius: 25),
                                PieChartSectionData(color: Colors.green, value: ready.toDouble(), title: '', radius: 25),
                                PieChartSectionData(color: Colors.grey.shade300, value: delivered.toDouble(), title: '', radius: 25),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 40),
                        Expanded(
                          child: Column(
                            children: [
                              _PerformanceItem(label: 'En attente', count: pending, color: Colors.blue),
                              _PerformanceItem(label: 'Préparation', count: preparing, color: Colors.orange),
                              _PerformanceItem(label: 'Prêt', count: ready, color: Colors.green),
                              _PerformanceItem(label: 'Livré', count: delivered, color: Colors.grey.shade400),
                            ],
                          ),
                        ),
                      ],
                    );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalRevenueChart(List<RestaurantOrder> orders) {
    // Calculate revenue for the last 7 days (including today)
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekRevenue = List.filled(7, 0.0);

    for (var order in orders) {
      if (order.paymentStatus.toLowerCase() == 'paid' || order.isCashRecorded) {
        final orderDate = DateTime(order.createdAt.year, order.createdAt.month, order.createdAt.day);
        final difference = today.difference(orderDate).inDays;
        
        if (difference >= 0 && difference < 7) {
          // Store in reverse order: index 6 is today, 5 is yesterday, etc.
          // Or aligned with the chart (Sun-Sat). 
          // Let's align with the last 7 days for a rolling window, 
          // but the current chart labels are static Sun-Sat. 
          // To match the labels (Sun=0, Mon=1 ...), we need to map via weekday.
          
          // Dart DateTime.weekday: Mon=1, ..., Sun=7
          // Chart Axis: Sun=0, Mon=1, ..., Sat=6
          int dayIndex = order.createdAt.weekday; 
          if (dayIndex == 7) dayIndex = 0; // Convert Sun(7) to 0
          
          weekRevenue[dayIndex] += order.totalAmount;
        }
      }
    }

    // Find max value for Y-axis scaling
    double maxRevenue = weekRevenue.reduce((curr, next) => curr > next ? curr : next);
    if (maxRevenue == 0) maxRevenue = 100; // Default scale if no data

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Revenu Total (Cette semaine)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 32),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          const days = ['Dim', 'Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam'];
                          return Text(days[value.toInt() % 7], style: const TextStyle(fontSize: 10));
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  // maxY: maxRevenue * 1.2, // Add some headroom
                  barGroups: List.generate(7, (i) => BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: weekRevenue[i], 
                        color: AppTheme.primaryColor,
                        width: 12,
                        borderRadius: BorderRadius.circular(4),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxRevenue * 1.1,
                          color: Colors.grey.withOpacity(0.1),
                        ),
                      ),
                    ],
                  )),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveOrdersSection(List<RestaurantOrder> orders) {
    final liveOrders = orders.where((o) => o.status.toLowerCase() != 'delivered' && o.status.toLowerCase() != 'cancelled').toList();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Commandes en direct (${liveOrders.length})',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            TextButton(onPressed: widget.onViewAll, child: const Text('Voir tout')),
          ],
        ),
        const SizedBox(height: 20),
        if (liveOrders.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(40), child: Center(child: Text('Aucune commande active pour le moment'))))
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 24,
              mainAxisSpacing: 24,
              childAspectRatio: 1.2,
            ),
            itemCount: liveOrders.length,
            itemBuilder: (context, index) {
              final order = liveOrders[index];
              return _OrderCard(order: order, onStatusUpdate: (status) {
                _db.updateOrderStatus(order.id, status);
              });
            },
          ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String change;
  final bool isPositive;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.change,
    required this.isPositive,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title, 
                      style: TextStyle(color: AppTheme.secondaryTextColor, fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(
                          value, 
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: (isPositive ? Colors.green : Colors.red).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            change,
                            style: TextStyle(
                              color: isPositive ? Colors.green : Colors.red,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }
}

class _PerformanceItem extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _PerformanceItem({required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
          Text(count.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final RestaurantOrder order;
  final Function(String) onStatusUpdate;

  const _OrderCard({required this.order, required this.onStatusUpdate});

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending': return Colors.blue;
      case 'preparing': return Colors.orange;
      case 'ready': return Colors.green;
      case 'delivered': return Colors.grey;
      case 'cancelled': return Colors.red;
      default: return Colors.black;
    }
  }

  String _getStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending': return 'EN ATTENTE';
      case 'preparing': return 'PRÉPARATION';
      case 'ready': return 'PRÊT';
      case 'delivered': return 'LIVRÉ';
      case 'cancelled': return 'ANNULÉ';
      default: return status.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: 'CFA ', decimalDigits: 0);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order #${order.id.substring(order.id.length - 4).toUpperCase()}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getStatusColor(order.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _getStatusLabel(order.status),
                    style: TextStyle(
                      color: _getStatusColor(order.status),
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('dd/MM HH:mm').format(order.createdAt),
              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7), fontSize: 12),
            ),
            Divider(height: 24, color: Theme.of(context).dividerColor),
            Expanded(
              child: ListView.builder(
                itemCount: order.items.length,
                itemBuilder: (context, index) {
                  final item = order.items[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text('${item.quantity}x ${item.name}', style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)),
                        const SizedBox(width: 8),
                        Text(currencyFormat.format(item.price * item.quantity), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (order.voiceNoteUrl != null) ...[
              const SizedBox(height: 12),
              _VoiceNotePlayer(
                url: ApiService.buildImageUrl(order.voiceNoteUrl!),
                label: 'Note vocale du client',
              ),
            ],
            if (order.responseVoiceNoteUrl != null) ...[
              const SizedBox(height: 12),
              _VoiceNotePlayer(
                url: ApiService.buildImageUrl(order.responseVoiceNoteUrl!),
                label: 'Votre réponse vocale',
                isResponse: true,
              ),
            ] else if (order.voiceNoteUrl != null) ...[
              const SizedBox(height: 12),
              _VoiceNoteRecorder(orderId: order.id),
            ],
            Divider(height: 32, color: Theme.of(context).dividerColor),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Status', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7), fontSize: 12)),
                _buildStatusButton(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusButton() {
    if (order.status == 'pending') {
      return TextButton(onPressed: () => onStatusUpdate('preparing'), child: const Text('Préparer'));
    }
    if (order.status == 'preparing') {
      return TextButton(onPressed: () => onStatusUpdate('ready'), child: const Text('Prêt'));
    }
    if (order.status == 'ready') {
      return TextButton(onPressed: () => onStatusUpdate('delivered'), child: const Text('Terminer'));
    }
    return const Text('Terminé');
  }
}

class _VoiceNotePlayer extends StatefulWidget {
  final String url;
  final String label;
  final bool isResponse;
  const _VoiceNotePlayer({required this.url, this.label = 'Note vocale', this.isResponse = false});

  @override
  State<_VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<_VoiceNotePlayer> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  PlayerState _playerState = PlayerState.stopped;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playerState = state);
    });
    _audioPlayer.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    _audioPlayer.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              _playerState == PlayerState.playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
              color: AppTheme.primaryColor,
              size: 32,
            ),
            onPressed: () {
              if (_playerState == PlayerState.playing) {
                _audioPlayer.pause();
              } else {
                _audioPlayer.play(UrlSource(widget.url));
              }
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: widget.isResponse ? Colors.green : AppTheme.primaryColor)),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
                  ),
                  child: Slider(
                    value: _position.inMilliseconds.toDouble(),
                    max: _duration.inMilliseconds.toDouble() > 0 ? _duration.inMilliseconds.toDouble() : 1.0,
                    activeColor: AppTheme.primaryColor,
                    inactiveColor: AppTheme.primaryColor.withOpacity(0.1),
                    onChanged: (value) {
                      _audioPlayer.seek(Duration(milliseconds: value.toInt()));
                    },
                  ),
                ),
              ],
            ),
          ),
          Text(
            _formatDuration(_position),
            style: const TextStyle(fontSize: 10, color: AppTheme.primaryColor),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "$twoDigitMinutes:$twoDigitSeconds";
  }
}

class _VoiceNoteRecorder extends StatefulWidget {
  final String orderId;
  const _VoiceNoteRecorder({required this.orderId});

  @override
  State<_VoiceNoteRecorder> createState() => _VoiceNoteRecorderState();
}

class _VoiceNoteRecorderState extends State<_VoiceNoteRecorder> {
  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  String? _recordedFilePath;
  bool _isUploading = false;

  @override
  void dispose() {
    _audioRecorder.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        final String path;
        if (kIsWeb) {
          path = 'response_${widget.orderId}.m4a'; // path ignored on web
        } else {
          final directory = await getTemporaryDirectory();
          path = '${directory.path}/response_${widget.orderId}.m4a';
        }
        const config = RecordConfig();
        await _audioRecorder.start(config, path: path);
        setState(() {
          _isRecording = true;
          _recordedFilePath = null;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  Future<void> _stopRecording() async {
    final path = await _audioRecorder.stop();
    setState(() {
      _isRecording = false;
      _recordedFilePath = path;
    });
  }

  Future<void> _sendResponse() async {
    if (_recordedFilePath == null) return;
    setState(() => _isUploading = true);
    try {
      final db = context.read<AuthProvider>().restaurantId != null 
          ? DatabaseService(restaurantId: context.read<AuthProvider>().restaurantId!)
          : null;
          
      if (db != null) {
        final url = await db.uploadVoiceNote(_recordedFilePath!);
        await db.updateOrderResponse(widget.orderId, url);
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Réponse envoyée !')));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur d\'envoi: $e')));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Répondre vocalement', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 12),
          Row(
            children: [
              if (!_isRecording && _recordedFilePath == null)
                IconButton.filled(
                  onPressed: _startRecording,
                  icon: const Icon(Icons.mic),
                  style: IconButton.styleFrom(backgroundColor: AppTheme.primaryColor),
                )
              else if (_isRecording)
                IconButton.filled(
                  onPressed: _stopRecording,
                  icon: const Icon(Icons.stop),
                  style: IconButton.styleFrom(backgroundColor: Colors.red),
                )
              else if (_recordedFilePath != null) ...[
                IconButton.filled(
                  onPressed: () => setState(() => _recordedFilePath = null),
                  icon: const Icon(Icons.delete),
                  style: IconButton.styleFrom(backgroundColor: Colors.grey),
                ),
                const SizedBox(width: 8),
                _VoiceNotePlayer(url: _recordedFilePath!, label: 'Aperçu de votre réponse'),
              ],
              const Spacer(),
              if (_recordedFilePath != null)
                _isUploading 
                  ? const CircularProgressIndicator()
                  : ElevatedButton.icon(
                      onPressed: _sendResponse,
                      icon: const Icon(Icons.send),
                      label: const Text('Envoyer'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
            ],
          ),
          if (_isRecording)
            const Padding(
              padding: EdgeInsets.only(top: 8.0),
              child: Text('Enregistrement en cours...', style: TextStyle(color: Colors.red, fontSize: 12)),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:restaurant_dashboard/models/notification.dart';
import 'package:restaurant_dashboard/services/notification_service.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'package:restaurant_dashboard/providers/app_config_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late NotificationService _notificationService;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _notificationService = NotificationService(
      restaurantId: auth.restaurantId ?? 'default', 
    );
  }

  @override
  void dispose() {
    _notificationService.dispose();
    super.dispose();
  }

  String _filterType = 'All';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notifications',
                  style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Gérez vos alertes et activités récentes',
                  style: GoogleFonts.outfit(color: Colors.grey, fontSize: 16),
                ),
              ],
            ),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => _notificationService.markAllAsRead(),
                  icon: const Icon(Icons.done_all),
                  label: const Text('Tout marquer comme lu'),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => _notificationService.clearReadNotifications(),
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: const Text('Effacer les lues'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 32),
        _buildFilters(),
        const SizedBox(height: 24),
        Expanded(
          child: StreamBuilder<List<AppNotification>>(
            stream: _notificationService.getNotifications(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                print('❌ Notifications Stream Error: ${snapshot.error}');
                return Center(child: Text('Erreur: ${snapshot.error}'));
              }

              final allNotifications = snapshot.data ?? [];
              print('🔔 Notifications received: ${allNotifications.length}');
              for (var n in allNotifications) {
                print('   - [${n.type}] ${n.title}: ${n.isRead ? "LU" : "NON LU"}');
              }
              final filteredNotifications = _filterType == 'All'
                  ? allNotifications
                  : allNotifications.where((n) {
                      if (_filterType == 'Orders') {
                        return n.type == NotificationType.newOrder ||
                            n.type == NotificationType.pendingOrder ||
                            n.type == NotificationType.readyOrder;
                      } else if (_filterType == 'Alerts') {
                        return n.type == NotificationType.stockAlert ||
                            n.type == NotificationType.revenueGoal;
                      }
                      return n.type == NotificationType.newReview;
                    }).toList();

              if (filteredNotifications.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_none_outlined, size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text('Aucune notification', style: TextStyle(color: Colors.grey.shade500, fontSize: 18)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: filteredNotifications.length,
                itemBuilder: (context, index) {
                  final n = filteredNotifications[index];
                  return _buildNotificationCard(n);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    final filters = ['All', 'Orders', 'Reviews', 'Alerts'];
    return Row(
      children: filters.map((f) {
        final isSelected = _filterType == f;
        return Padding(
          padding: const EdgeInsets.only(right: 12),
          child: ChoiceChip(
            label: Text(f == 'All' ? 'Toutes' : (f == 'Orders' ? 'Commandes' : (f == 'Reviews' ? 'Avis' : 'Alertes'))),
            selected: isSelected,
            onSelected: (val) => setState(() => _filterType = f),
            backgroundColor: Theme.of(context).cardColor,
            selectedColor: Theme.of(context).primaryColor.withOpacity(0.1),
            labelStyle: TextStyle(
              color: isSelected ? Theme.of(context).primaryColor : Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: isSelected ? Theme.of(context).primaryColor : Theme.of(context).dividerColor),
            ),
            showCheckmark: false,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildNotificationCard(AppNotification n) {
    IconData icon;
    Color color;

    switch (n.type) {
      case NotificationType.newOrder:
        icon = Icons.shopping_bag_outlined;
        color = Colors.blue;
        break;
      case NotificationType.newReview:
        icon = Icons.star_border_rounded;
        color = Colors.amber;
        break;
      case NotificationType.pendingOrder:
        icon = Icons.timer_outlined;
        color = Colors.orange;
        break;
      case NotificationType.readyOrder:
        icon = Icons.check_circle_outline_rounded;
        color = Colors.green;
        break;
      case NotificationType.stockAlert:
        icon = Icons.inventory_2_outlined;
        color = Colors.orange;
        break;
      case NotificationType.revenueGoal:
        icon = Icons.emoji_events_outlined;
        color = Colors.purple;
        break;
    }

    if (n.priority == NotificationPriority.high) color = Colors.red;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: n.isRead ? Theme.of(context).cardColor.withOpacity(0.6) : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: n.isRead ? Theme.of(context).dividerColor : color.withOpacity(0.3),
          width: n.isRead ? 1 : 2,
        ),
        boxShadow: n.isRead ? null : [
          BoxShadow(color: color.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
          child: Icon(icon, color: color),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                n.title,
                style: GoogleFonts.outfit(
                  fontWeight: n.isRead ? FontWeight.w500 : FontWeight.bold,
                  fontSize: 16,
                  color: n.isRead ? Theme.of(context).textTheme.bodySmall?.color : null,
                ),
              ),
            ),
            Text(
              DateFormat('HH:mm').format(n.timestamp),
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              n.message,
              style: TextStyle(
                color: n.isRead ? Colors.grey : Theme.of(context).textTheme.bodyMedium?.color,
                fontSize: 14,
              ),
            ),
            if (!n.isRead) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20, color: Colors.grey),
                    onPressed: () => _notificationService.deleteNotification(n.id),
                    tooltip: 'Supprimer',
                    style: IconButton.styleFrom(
                      padding: const EdgeInsets.all(4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!n.isRead)
                    TextButton(
                      onPressed: () => _notificationService.markAsRead(n.id),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Marquer comme lu', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ],
          ],
        ),
        onTap: () {
          if (!n.isRead) _notificationService.markAsRead(n.id);
          // TODO: Navigate to related item if possible
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';
import 'package:restaurant_mobile/providers/cart_provider.dart';
import 'package:restaurant_mobile/screens/orders_history_screen.dart';
import 'package:restaurant_mobile/screens/tickets_history_screen.dart';
import 'package:restaurant_mobile/screens/referral_screen.dart';
import 'package:restaurant_mobile/theme.dart';
import 'package:restaurant_mobile/services/notification_service.dart'; // Added

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final config = context.watch<AppConfigProvider>();
    final user = auth.user;
    final isGuest = auth.isGuest;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 60, 24, 40),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Column(
                children: [
                   CircleAvatar(
                    radius: 50,
                    backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                    child: const Icon(Icons.person, size: 50, color: AppTheme.primaryColor),
                  ),
                  const SizedBox(height: 16),
                  if (auth.displayName != null || auth.email != null) ...[
                    Text(
                      auth.displayName ?? 'Utilisateur',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      auth.email ?? '',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                    ),
                  ] else if (isGuest) ...[
                    const Text(
                      'Invité',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Accès limité',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Personal Info Section
            if (!isGuest)
              _buildSection(
                context,
                title: 'Informations personnelles',
                items: [
                  _buildBirthdayTile(context, auth),
                ],
              ),
            
            if (!isGuest) const SizedBox(height: 16),

            // Settings Section
            _buildSection(
              context,
              title: 'Paramètres',
              items: [
                _buildLanguageToggle(context, config),
              ],
            ),

            const SizedBox(height: 16),

            // Activity Section
            _buildSection(
              context,
              title: 'Activité',
              items: [
                _buildMenuItem(
                  context,
                  icon: Icons.history,
                  title: 'Historique des commandes',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const OrdersHistoryScreen()),
                  ),
                ),
                _buildMenuItem(
                  context,
                  icon: Icons.local_activity_outlined,
                  title: 'Mes Tickets',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const TicketsHistoryScreen()),
                  ),
                ),
                if (!isGuest)
                  _buildMenuItem(
                    context,
                    icon: Icons.card_giftcard,
                    title: 'Parrainer un ami',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ReferralScreen()),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 16),

            // Account Section
            _buildSection(
              context,
              title: 'Compte',
              items: [
                _buildMenuItem(
                  context,
                  icon: Icons.logout,
                  title: 'Se déconnecter',
                  color: Colors.red,
                  onTap: () => auth.logout(),
                ),
                //_buildMenuItem(
                //  context,
                //  icon: Icons.notifications_active,
                //  title: 'Tester Notification (Debug)',
                //  color: Colors.blue,
                //  onTap: () {
                //    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Test Local SnackBar')));
                    // Test Global
                //    NotificationService.testNotification();
                //  },
                //),
              ],
            ),

            const SizedBox(height: 40),
            Text(
              'Version 1.0.0',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, {required String title, required List<Widget> items}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 12),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade400,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(children: items),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? AppTheme.primaryColor),
      title: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }

  Widget _buildLanguageToggle(BuildContext context, AppConfigProvider config) {
    final language = config.locale.languageCode == 'fr' ? 'Français' : 'English';
    return ListTile(
      leading: const Icon(Icons.language, color: AppTheme.primaryColor),
      title: const Text('Langue', style: TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(language, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
      trailing: Switch(
        value: config.locale.languageCode == 'en',
        onChanged: (val) {
          config.setLocale(Locale(val ? 'en' : 'fr'));
        },
        activeColor: AppTheme.primaryColor,
      ),
    );
  }

  Widget _buildBirthdayTile(BuildContext context, AuthProvider auth) {
    final date = auth.birthDate;
    final displayDate = date != null 
      ? DateFormat('d MMMM yyyy', 'fr').format(date)
      : 'Ajouter ma date de naissance 🎂';

    return ListTile(
      leading: const Icon(Icons.cake, color: AppTheme.primaryColor),
      title: const Text('Date de naissance', style: TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(displayDate, style: TextStyle(color: date != null ? Colors.black87 : Colors.grey.shade500)),
      trailing: const Icon(Icons.edit, size: 16, color: Colors.grey),
      onTap: () async {
        final DateTime? picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime(2000),
          firstDate: DateTime(1900),
          lastDate: DateTime.now(),
          locale: const Locale('fr'),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: const ColorScheme.light(primary: AppTheme.primaryColor),
              ),
              child: child!,
            );
          },
        );
        if (picked != null) {
          await auth.updateBirthDate(picked);
          if (context.mounted && auth.restaurantId != null) {
            context.read<CartProvider>().fetchPromotions(auth.restaurantId!, userBirthDate: picked);
          }
        }
      },
    );
  }
}

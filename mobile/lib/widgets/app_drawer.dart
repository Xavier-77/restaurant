import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';
import 'package:restaurant_mobile/theme.dart';
import 'package:restaurant_mobile/screens/referral_screen.dart';
import 'package:restaurant_mobile/screens/about_screen.dart';
import 'package:restaurant_mobile/screens/help_screen.dart';
import 'package:restaurant_mobile/screens/legal_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final config = context.watch<AppConfigProvider>();
    final user = auth.user;

    return Drawer(
      child: Column(
        children: [
          // Header
          UserAccountsDrawerHeader(
            accountName: Text(
              auth.displayName ?? (auth.isGuest ? 'Invité' : 'Bienvenue'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            accountEmail: Text(auth.email ?? 'Accès limité'),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(
                Icons.person,
                color: AppTheme.primaryColor,
                size: 32,
              ),
            ),
            decoration: const BoxDecoration(
              color: AppTheme.primaryColor,
            ),
          ),

          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // Quick Actions
                _buildSectionHeader('ACTIONS'),
                ListTile(
                  leading: const Icon(Icons.qr_code_scanner),
                  title: const Text('Scanner une Table'),
                  onTap: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Fonctionnalité bientôt disponible !')),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.card_giftcard),
                  title: const Text('Parrainer un ami'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ReferralScreen()),
                    );
                  },
                ),
                const Divider(),

                // Restaurant Info
                _buildSectionHeader('RESTAURANT'),
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('Horaires d\'ouverture'),
                  onTap: () {
                    Navigator.pop(context);
                    _showOpeningHours(context, config);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Nous trouver'),
                  onTap: () async {
                    Navigator.pop(context);
                    final url = 'https://www.google.com/maps/search/?api=1&query=${config.latitude},${config.longitude}';
                    if (await canLaunchUrl(Uri.parse(url))) {
                      await launchUrl(Uri.parse(url));
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('À propos de nous'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AboutScreen()),
                    );
                  },
                ),

                const Divider(),

                // Support
                _buildSectionHeader('AIDE ET LÉGAL'),
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('Aide & FAQ'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const HelpScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.gavel_outlined),
                  title: const Text('Mentions Légales'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const LegalScreen()),
                    );
                  },
                ),
              ],
            ),
          ),

          // Bottom Section
          const Divider(),
          ListTile(
            leading: Icon(
              Theme.of(context).brightness == Brightness.dark 
                ? Icons.light_mode 
                : Icons.dark_mode,
            ),
            title: const Text('Mode Sombre'),
            trailing: Switch(
              value: Theme.of(context).brightness == Brightness.dark,
              onChanged: (val) {
                // Assuming AppConfigProvider has dark mode toggle or using ThemeProvider
                // In this project it seems localized in AppConfigProvider theme logic
                config.toggleTheme();
              },
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.grey.shade500,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  void _showOpeningHours(BuildContext context, AppConfigProvider config) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Horaires d\'ouverture'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _hourRow('Lundi - Vendredi', '08:00 - 22:00'),
            _hourRow('Samedi', '09:00 - 23:00'),
            _hourRow('Dimanche', '10:00 - 21:00'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _hourRow(String day, String hours) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(day, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(hours, style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';

class DebugConfigScreen extends StatelessWidget {
  const DebugConfigScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfigProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuration Debug'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('État de la Migration', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  SizedBox(height: 8),
                  Text('Statut: Terminé ✅'),
                  Text('Backend: Spring Boot API'),
                  Text('Firebase: Supprimé 🗑️'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          ListTile(
            title: const Text('Version de l\'API'),
            subtitle: const Text('v1.0.0 (Spring Boot 3.3.4)'),
            trailing: const Icon(Icons.info_outline),
            onTap: () {},
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('Utiliser Backend Spring Boot'),
            subtitle: const Text('Toujours Activé (Host: localhost:8080)'),
            value: true,
            onChanged: (val) {
              // Migration completes, always use Spring
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Le backend Spring Boot est désormais le seul moteur de l\'application.'))
              );
            },
            activeColor: Colors.blue,
          ),
          const SizedBox(height: 40),
          Center(
            child: Text(
              'Restaurant Mobile Migration v1.0',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

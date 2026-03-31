import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:restaurant_dashboard/services/super_admin_api_service.dart';
import 'package:restaurant_dashboard/screens/admin/restaurant_details_screen.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'package:restaurant_dashboard/services/database_service.dart';

class SuperAdminScreen extends StatefulWidget {
  const SuperAdminScreen({super.key});

  @override
  State<SuperAdminScreen> createState() => _SuperAdminScreenState();
}

class _SuperAdminScreenState extends State<SuperAdminScreen> {
  late DatabaseService _db;
  late Future<Map<String, dynamic>> _statsFuture;
  late Future<List<Map<String, dynamic>>> _restaurantsFuture;

  @override
  void initState() {
    super.initState();
    _db = DatabaseService();
    _statsFuture = SuperAdminApiService.getGlobalStats();
    _restaurantsFuture = _db.getAllRestaurants();
  }

  void _refresh() {
    setState(() {
      _statsFuture = SuperAdminApiService.getGlobalStats();
      _restaurantsFuture = _db.getAllRestaurants();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        const SizedBox(height: 32),
        _buildStatsOverview(),
        const SizedBox(height: 32),
        Text(
          'Tous les Restaurants',
          style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _restaurantsFuture,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Erreur: ${snapshot.error}'));
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data ?? [];

              if (docs.isEmpty) {
                return const Center(child: Text('Aucun restaurant trouvé.'));
              }

              return GridView.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 400,
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 20,
                  childAspectRatio: 1.3,
                ),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index];
                  final id = data['id'] ?? index.toString();
                  return _buildRestaurantCard(id, data);
                },
              );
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
              'Super Admin Dashboard',
              style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            Text(
              'Gérez les restaurants (Tenants)',
              style: GoogleFonts.outfit(color: Colors.grey, fontSize: 16),
            ),
          ],
        ),
        ElevatedButton.icon(
          onPressed: () => _showAddRestaurantDialog(context),
          icon: const Icon(Icons.add),
          label: const Text('Nouveau Restaurant'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsOverview() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _statsFuture,
      builder: (context, snapshot) {
        final data = snapshot.data ?? {'totalRestaurants': 0, 'activeRestaurants': 0, 'inactiveRestaurants': 0};
        
        return Row(
          children: [
            _buildStatCard('Total Restaurants', data['totalRestaurants'].toString(), Icons.storefront, Colors.blue),
            const SizedBox(width: 20),
            _buildStatCard('Actifs', data['activeRestaurants'].toString(), Icons.check_circle_outline, Colors.green),
            const SizedBox(width: 20),
            _buildStatCard('Inactifs/Bloqués', data['inactiveRestaurants'].toString(), Icons.block_flipped, Colors.red),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                Text(value, style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAddRestaurantDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final addressController = TextEditingController();
    final adminEmailController = TextEditingController();
    final adminNameController = TextEditingController();
    final adminPasswordController = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Ajouter un Restaurant', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Info Restaurant', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Nom du Restaurant', border: OutlineInputBorder()),
                    validator: (v) => v!.isEmpty ? 'Requis' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressController,
                    decoration: const InputDecoration(labelText: 'Adresse', border: OutlineInputBorder()),
                    validator: (v) => v!.isEmpty ? 'Requis' : null,
                  ),
                  const SizedBox(height: 24),
                  const Text('Compte Admin', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: adminNameController,
                    decoration: const InputDecoration(labelText: 'Nom complet de l\'admin', border: OutlineInputBorder()),
                    validator: (v) => v!.isEmpty ? 'Requis' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: adminEmailController,
                    decoration: const InputDecoration(labelText: 'Email @', border: OutlineInputBorder()),
                    validator: (v) => v!.isEmpty ? 'Requis' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: adminPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Mot de passe initial', border: OutlineInputBorder()),
                    validator: (v) => v!.length < 6 ? 'Min 6 caractères' : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: isSaving ? null : () async {
                if (!formKey.currentState!.validate()) return;
                setDialogState(() => isSaving = true);
                try {
                  await SuperAdminApiService.createRestaurant({
                    'name': nameController.text.trim(),
                    'address': addressController.text.trim(),
                    'adminEmail': adminEmailController.text.trim(),
                    'adminName': adminNameController.text.trim(),
                    'adminPassword': adminPasswordController.text.trim(),
                  });
                  Navigator.pop(dialogContext);
                  _refresh();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red));
                } finally {
                  setDialogState(() => isSaving = false);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.white),
              child: isSaving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Créer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRestaurantCard(String id, Map<String, dynamic> data) {
    final bool isActive = data['active'] ?? data['isActive'] ?? true;
    final String? subEndStr = data['subscriptionEndDate'];
    DateTime? subEnd;
    if (subEndStr != null) {
      subEnd = DateTime.tryParse(subEndStr);
    }
    
    final bool isExpired = subEnd != null && subEnd.isBefore(DateTime.now());

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: (isActive && !isExpired ? AppTheme.primaryColor : Colors.grey).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isActive && !isExpired ? Icons.restaurant : Icons.block,
                    color: isActive && !isExpired ? AppTheme.primaryColor : Colors.grey
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['name'] ?? 'Nom Inconnu',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'ID: $id',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(isActive, isExpired),
              ],
            ),
            const Divider(height: 30),
            _buildInfoRow(Icons.location_on_outlined, data['address'] ?? 'Adresse non définie'),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.calendar_today_outlined, _getSubscriptionText(subEnd)),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RestaurantDetailsScreen(
                          restaurantId: id,
                          data: data,
                        ),
                      ),
                    ).then((_) => _refresh());
                  },
                  child: const Text('Gérer & Détails'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(bool isActive, bool isExpired) {
    Color color = Colors.green;
    String label = 'Actif';
    
    if (!isActive) {
      color = Colors.red;
      label = 'Désactivé';
    } else if (isExpired) {
      color = Colors.orange;
      label = 'Echéance';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  String _getSubscriptionText(DateTime? end) {
    if (end == null) return 'Pas d\'abonnement';
    final now = DateTime.now();
    if (end.isBefore(now)) {
      return 'Expiré le ${DateFormat('dd MMM yyyy').format(end)}';
    }
    final diff = end.difference(now);
    final days = (diff.inHours / 24).ceil();
    return 'Expire dans $days jour${days > 1 ? 's' : ''}';
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, color: AppTheme.secondaryTextColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

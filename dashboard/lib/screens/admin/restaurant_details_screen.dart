import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:restaurant_dashboard/services/super_admin_api_service.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'package:restaurant_dashboard/services/database_service.dart';

class RestaurantDetailsScreen extends StatefulWidget {
  final String restaurantId;
  final Map<String, dynamic> data;

  const RestaurantDetailsScreen({super.key, required this.restaurantId, required this.data});

  @override
  State<RestaurantDetailsScreen> createState() => _RestaurantDetailsScreenState();
}

class _RestaurantDetailsScreenState extends State<RestaurantDetailsScreen> {
  late TextEditingController _subMonthsController;
  late bool _isActive;
  bool _isLoading = false;
  Future<Map<String, dynamic>>? _adminDetailsFuture;

  @override
  void initState() {
    super.initState();
    _subMonthsController = TextEditingController(text: '1');
    // Important: Handle both 'active' (Spring default) and 'isActive' naming
    _isActive = widget.data['active'] ?? widget.data['isActive'] ?? true;
    _adminDetailsFuture = SuperAdminApiService.getAdminDetails(widget.restaurantId);
  }

  @override
  void dispose() {
    _subMonthsController.dispose();
    super.dispose();
  }

  Future<void> _updateStatus() async {
    setState(() => _isLoading = true);
    try {
      await SuperAdminApiService.updateStatus(widget.restaurantId, _isActive);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Statut de blocage mis à jour')),
        );
        Navigator.pop(context); // Refresh parent
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _extendSubscription() async {
    final months = int.tryParse(_subMonthsController.text);
    if (months == null || months <= 0) return;
    
    setState(() => _isLoading = true);
    try {
      await SuperAdminApiService.updateSubscription(widget.restaurantId, months);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Abonnement prolongé avec succès')),
        );
        Navigator.pop(context); // Refresh parent
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(widget.data['name'] ?? 'Détails Restaurant', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeaderBanner(),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildManagementSection(),
                  const SizedBox(height: 32),
                  _buildSectionHeader(Icons.info_outline, 'Informations Générales'),
                  const SizedBox(height: 16),
                  _buildInfoLabel('NOM DU RESTAURANT', widget.data['name'] ?? 'N/A'),
                  const SizedBox(height: 16),
                  _buildInfoLabel('ADRESSE COMPLÈTE', widget.data['address'] ?? 'N/A'),
                  const SizedBox(height: 32),
                  _buildAdminDetailsSection(),
                  const SizedBox(height: 48),
                  _buildDangerZone(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderBanner() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
            child: const Icon(Icons.storefront, size: 40, color: AppTheme.primaryColor),
          ),
          const SizedBox(height: 16),
          Text(
            widget.data['name'] ?? 'Sans Nom',
            style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(
            'ID: ${widget.restaurantId}',
            style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.blueGrey),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueGrey),
        ),
      ],
    );
  }

  Widget _buildInfoLabel(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey[600], letterSpacing: 1.1),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: GoogleFonts.outfit(fontSize: 16, color: Colors.black87),
        ),
        const Divider(height: 24),
      ],
    );
  }

  Widget _buildManagementSection() {
    final String? subEndStr = widget.data['subscriptionEndDate'];
    DateTime? subEnd;
    if (subEndStr != null) {
      subEnd = DateTime.tryParse(subEndStr);
    }
    final bool isExpired = subEnd != null && subEnd.isBefore(DateTime.now());

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.withOpacity(0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('STATUT DU COMPTE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: (_isActive && !isExpired) ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        !_isActive ? 'BLOQUÉ MANUELLEMENT' : (isExpired ? 'ABONNEMENT EXPIRÉ' : 'ACTIF'),
                        style: TextStyle(
                          color: (_isActive && !isExpired) ? Colors.green : Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                Switch.adaptive(
                  value: _isActive,
                  activeColor: Colors.green,
                  onChanged: (val) {
                    setState(() => _isActive = val);
                    _updateStatus(); // Update immediately
                  },
                ),
              ],
            ),
            const Divider(height: 40),
            _buildSubscriptionSectionInner(subEnd, isExpired),
          ],
        ),
      ),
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

  Widget _buildSubscriptionSectionInner(DateTime? subEnd, bool isExpired) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('ABONNEMENT', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
            if (subEnd != null)
              Text(
                _getSubscriptionText(subEnd),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _subMonthsController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'Nombre de mois',
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: _isLoading ? null : _extendSubscription,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black87,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isLoading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Prolonger'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAdminDetailsSection() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _adminDetailsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: LinearProgressIndicator());
        }
        final admin = snapshot.data;
        if (admin == null) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(Icons.admin_panel_settings_outlined, 'Compte Administrateur'),
            const SizedBox(height: 16),
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person, color: Colors.blueGrey)),
              title: Text(admin['name'] ?? 'Inconnu', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(admin['email'] ?? 'Email non défini'),
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.withOpacity(0.1)),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDangerZone() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Zone Dangereuse',
          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.red.withOpacity(0.3)),
            borderRadius: BorderRadius.circular(8),
            color: Colors.red.withOpacity(0.05),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Supprimer ce restaurant',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cette action est irréversible. Toutes les données associées (commandes, menus, etc.) seront perdues.',
                style: TextStyle(fontSize: 13, color: Colors.red),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => _showDeleteConfirmation(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                ),
                child: const Text('SUPPRIMER DÉFINITIVEMENT'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    final confirmController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Êtes-vous sûr ?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Cette action supprimera définitivement ce restaurant et toutes ses données.'),
            const SizedBox(height: 16),
            const Text('Veuillez taper "SUPPRIMER" pour confirmer :'),
            const SizedBox(height: 8),
            TextField(
              controller: confirmController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'SUPPRIMER',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (confirmController.text != 'SUPPRIMER') {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Texte de confirmation incorrect')),
                );
                return;
              }
              
              Navigator.pop(dialogContext); // Close dialog
              setState(() => _isLoading = true);
              
              try {
                // Initialize service with this restaurant's ID
                final db = DatabaseService(restaurantId: widget.restaurantId);
                await db.deleteRestaurant();
                
                if (mounted) {
                  setState(() => _isLoading = false);
                  Navigator.of(context).pop(); // Close screen using PARENT context
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Restaurant supprimé avec succès')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  setState(() => _isLoading = false);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Erreur suppression: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Confirmer la suppression'),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'package:restaurant_dashboard/services/stock_api_service.dart';
import 'package:restaurant_dashboard/theme.dart';

class StockManagementScreen extends StatefulWidget {
  const StockManagementScreen({super.key});

  @override
  State<StockManagementScreen> createState() => _StockManagementScreenState();
}

class _StockManagementScreenState extends State<StockManagementScreen> {
  List<Map<String, dynamic>> _stockItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStock();
  }

  Future<void> _loadStock() async {
    setState(() => _isLoading = true);
    try {
      final restaurantId = context.read<AuthProvider>().restaurantId;
      if (restaurantId != null) {
        final data = await StockApiService.getStock(restaurantId);
        setState(() => _stockItems = data);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Gestion des Stocks (Matières Premières)', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStock,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ElevatedButton.icon(
              onPressed: () => _showAddMaterialDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Ajouter une matière'),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _stockItems.isEmpty
              ? _buildEmptyState()
              : _buildStockList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey.withOpacity(0.5)),
          const SizedBox(height: 16),
          Text('Aucune matière première trouvée', style: GoogleFonts.outfit(fontSize: 18, color: Colors.grey)),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => _showAddMaterialDialog(),
            child: const Text('Ajouter votre premier article'),
          ),
        ],
      ),
    );
  }

  Widget _buildStockList() {
    return ListView.builder(
      itemCount: _stockItems.length,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final item = _stockItems[index];
        final currentStock = (item['currentStock'] as num).toDouble();
        final threshold = (item['lowStockThreshold'] as num).toDouble();
        final isLow = currentStock <= threshold;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            title: Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Text('Unité: ${item['unit']}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$currentStock ${item['unit']}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isLow ? Colors.red : Colors.green,
                      ),
                    ),
                    if (isLow)
                      const Text(
                        'Stock faible!',
                        style: TextStyle(fontSize: 10, color: Colors.red, fontWeight: FontWeight.bold),
                      ),
                  ],
                ),
                const SizedBox(width: 16),
                PopupMenuButton(
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'IN', child: Text('Réapprovisionner')),
                    const PopupMenuItem(value: 'OUT', child: Text('Retirer du stock')),
                    const PopupMenuItem(value: 'HISTORY', child: Text('Historique')),
                  ],
                  onSelected: (value) {
                    if (value == 'HISTORY') {
                      _showHistory(item['id'], item['name']);
                    } else {
                      _showTransactionDialog(item['id'], item['name'], value as String);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAddMaterialDialog() {
    final nameController = TextEditingController();
    final unitController = TextEditingController(text: 'KG');
    final thresholdController = TextEditingController(text: '5.0');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nouvelle Matière Première'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nom (ex: Farine)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.drive_file_rename_outline),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: unitController,
                decoration: const InputDecoration(
                  labelText: 'Unité (ex: KG, LITRE, UNITE)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.scale),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: thresholdController,
                decoration: const InputDecoration(
                  labelText: 'Seuil d\'alerte',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.warning_amber_rounded),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              try {
                final restaurantId = context.read<AuthProvider>().restaurantId;
                await StockApiService.createMaterial({
                  'restaurantId': restaurantId,
                  'name': nameController.text,
                  'unit': unitController.text,
                  'lowStockThreshold': double.parse(thresholdController.text),
                });
                Navigator.pop(context);
                _loadStock();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
              }
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  void _showTransactionDialog(String id, String name, String type) {
    final qtyController = TextEditingController();
    final reasonController = TextEditingController();
    final currentItem = _stockItems.firstWhere((item) => item['id'] == id);
    final currentStock = (currentItem['currentStock'] as num).toDouble();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(type == 'IN' ? 'Réapprovisionner $name' : 'Retirer de $name'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qtyController,
              decoration: const InputDecoration(
                labelText: 'Quantité',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.add_shopping_cart),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController, 
              decoration: const InputDecoration(
                labelText: 'Raison (ex: Achat, Utilisation)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.notes),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              try {
                final qty = double.parse(qtyController.text);
                if (type == 'OUT' && qty > currentStock) {
                   ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Erreur: Quantité supérieure au stock actuel')),
                  );
                  return;
                }
                await StockApiService.addTransaction(
                  id,
                  qty,
                  type,
                  reasonController.text,
                );
                Navigator.pop(context);
                _loadStock();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
              }
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );
  }

  void _showHistory(String id, String name) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Historique: $name'),
        content: FutureBuilder<List<Map<String, dynamic>>>(
          future: StockApiService.getHistory(id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()));
            if (!snapshot.hasData || snapshot.data!.isEmpty) return const Text('Aucun historique');
            
            return SizedBox(
              width: 400,
              height: 400,
              child: ListView.builder(
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final t = snapshot.data![index];
                  final isAdd = t['type'] == 'IN';
                  return ListTile(
                    leading: Icon(isAdd ? Icons.add_circle : Icons.remove_circle, color: isAdd ? Colors.green : Colors.red),
                    title: Text('${isAdd ? "+" : "-"}${t['quantity']}'),
                    subtitle: Text('${t['reason'] ?? ''}'),
                    trailing: Text(t['createdAt'].toString().substring(0, 10)),
                  );
                },
              ),
            );
          },
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer'))],
      ),
    );
  }
}

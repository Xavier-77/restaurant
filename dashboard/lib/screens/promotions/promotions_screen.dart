import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'package:restaurant_dashboard/models/promotion.dart';
import 'package:restaurant_dashboard/screens/promotions/create_promotion_screen.dart';
import 'package:intl/intl.dart';
import 'package:restaurant_dashboard/services/promotion_service.dart';

class PromotionsScreen extends StatefulWidget {
  const PromotionsScreen({super.key});

  @override
  State<PromotionsScreen> createState() => _PromotionsScreenState();
}

class _PromotionsScreenState extends State<PromotionsScreen> {
  late PromotionService _promotionService;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _promotionService = PromotionService(restaurantId: auth.restaurantId);
  }

  @override
  void dispose() {
    _promotionService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Promotions'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CreatePromotionScreen()),
                ).then((_) => _promotionService.refresh());
              },
              icon: const Icon(Icons.add),
              label: const Text('Nouvelle Promo'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<Promotion>>(
        stream: _promotionService.getPromotions(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Erreur: ${snapshot.error}'));
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final promos = snapshot.data ?? [];

          if (promos.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_offer_outlined, size: 80, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  const Text('Aucune promotion active.', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const CreatePromotionScreen()),
                      ).then((_)=> _promotionService.refresh());
                    },
                    child: const Text('Créer ma première promotion'),
                  )
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: promos.length,
            itemBuilder: (context, index) {
              final promo = promos[index];

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (promo.isBirthdayPromo)
                                      const Padding(
                                        padding: EdgeInsets.only(right: 8.0),
                                        child: Text('🎂', style: TextStyle(fontSize: 20)),
                                      ),
                                    Expanded(
                                        child: Text(promo.title,
                                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${promo.discountValue.toInt()}% de réduction',
                                  style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: promo.isActive,
                            onChanged: (val) async {
                              final updated = Promotion(
                                id: promo.id,
                                title: promo.title,
                                description: promo.description,
                                discountValue: promo.discountValue,
                                discountType: promo.discountType,
                                minOrderAmount: promo.minOrderAmount,
                                startDate: promo.startDate,
                                endDate: promo.endDate,
                                isActive: val,
                                isBirthdayPromo: promo.isBirthdayPromo,
                                targetItems: promo.targetItems,
                              );
                              await _promotionService.updatePromotion(promo.id, updated);
                            },
                            activeColor: AppTheme.primaryColor,
                          ),
                        ],
                      ),
                      if (promo.description.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          promo.description,
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                        ),
                      ],
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Du ${DateFormat('dd/MM/yyyy HH:mm').format(promo.startDate)} au ${DateFormat('dd/MM/yyyy HH:mm').format(promo.endDate)}',
                            style: const TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Supprimer ?'),
                                  content: const Text('Voulez-vous vraiment supprimer cette promotion ?'),
                                  actions: [
                                    TextButton(
                                        onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
                                    TextButton(
                                        onPressed: () => Navigator.pop(context, true),
                                        child: const Text('Supprimer', style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              );

                              if (confirm == true) {
                                await _promotionService.deletePromotion(promo.id);
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

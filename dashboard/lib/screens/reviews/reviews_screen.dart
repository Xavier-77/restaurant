import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:restaurant_dashboard/services/database_service.dart';
import 'package:restaurant_dashboard/services/sse_service.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'dart:async';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  int _selectedFilter = 0; // 0 = All, 5 = 5 stars, etc.

  late DatabaseService _db;
  StreamSubscription? _sseSubscription;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('fr', null);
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
    _db = DatabaseService(restaurantId: auth.restaurantId);
    
    _sseSubscription?.cancel();
    _sseSubscription = SseService().eventStream.listen((event) {
      if (event.type == 'REVIEW_UPDATED') {
        debugPrint('🔄 Review updated, refreshing list...');
        _db.refreshReviews();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Avis Clients',
              style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Gérez les retours de vos clients et votre réputation',
              style: TextStyle(
                color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _db.getReviews(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) return Center(child: SelectableText('Erreur: ${snapshot.error}'));
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

                  final reviews = snapshot.data ?? [];

                  final filteredReviews = _selectedFilter == 0
                      ? reviews
                      : reviews.where((r) => (r['rating'] as num).toInt() == _selectedFilter).toList();

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left Column: Summary
                      Expanded(
                        flex: 1,
                        child: _buildSummaryCard(context, reviews),
                      ),
                      const SizedBox(width: 24),
                      // Right Column: Review List
                      Expanded(
                        flex: 2,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildFilterTabs(),
                                const SizedBox(height: 20),
                                Expanded(
                                  child: filteredReviews.isEmpty
                                      ? const Center(child: Text('Aucun avis trouvé'))
                                      : ListView.separated(
                                          itemCount: filteredReviews.length,
                                          separatorBuilder: (ctx, i) => const Divider(height: 32),
                                          itemBuilder: (ctx, i) => _buildReviewItem(context, filteredReviews[i]),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, List<Map<String, dynamic>> reviews) {
    if (reviews.isEmpty) {
      return const Card(child: Center(child: Text("Aucun avis pour le moment")));
    }
    
    double average = reviews.map((m) => (m['rating'] as num).toDouble()).reduce((a, b) => a + b) / reviews.length;
    
    // Calculate counts
    int total = reviews.length;
    int c5 = reviews.where((r) => (r['rating'] as num).toInt() == 5).length;
    int c4 = reviews.where((r) => (r['rating'] as num).toInt() == 4).length;
    int c3 = reviews.where((r) => (r['rating'] as num).toInt() == 3).length;
    int c2 = reviews.where((r) => (r['rating'] as num).toInt() == 2).length;
    int c1 = reviews.where((r) => (r['rating'] as num).toInt() == 1).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              average.toStringAsFixed(1),
              style: GoogleFonts.outfit(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
            ),
            _buildStarRating(average.round(), size: 24),
            const SizedBox(height: 8),
            Text(
              '$total avis au total',
              style: const TextStyle(color: AppTheme.secondaryTextColor),
            ),
            const SizedBox(height: 32),
            _buildRatingBar(5, total > 0 ? c5 / total : 0),
            _buildRatingBar(4, total > 0 ? c4 / total : 0),
            _buildRatingBar(3, total > 0 ? c3 / total : 0),
            _buildRatingBar(2, total > 0 ? c2 / total : 0),
            _buildRatingBar(1, total > 0 ? c1 / total : 0),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingBar(int stars, double percentage) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Text('$stars', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percentage,
                backgroundColor: AppTheme.borderColor.withOpacity(0.3),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
                minHeight: 8,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 30,
            child: Text(
              '${(percentage * 100).toInt()}%',
              style: const TextStyle(fontSize: 12, color: AppTheme.secondaryTextColor),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip('Tous', 0),
          const SizedBox(width: 8),
          _buildFilterChip('5 Étoiles', 5),
          const SizedBox(width: 8),
          _buildFilterChip('4 Étoiles', 4),
          const SizedBox(width: 8),
          _buildFilterChip('3 Étoiles', 3),
          const SizedBox(width: 8),
          _buildFilterChip('Moins de 3', 1), // Simplified logic for demo
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int value) {
    final isSelected = _selectedFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (bool selected) {
        setState(() {
          _selectedFilter = value;
        });
      },
      selectedColor: AppTheme.primaryColor.withOpacity(0.2),
      checkmarkColor: AppTheme.primaryColor,
      labelStyle: TextStyle(
        color: isSelected ? AppTheme.primaryColor : AppTheme.secondaryTextColor,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      backgroundColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppTheme.primaryColor : AppTheme.borderColor,
        ),
      ),
    );
  }

  Widget _buildReviewItem(BuildContext context, Map<String, dynamic> review) {
    final date = _parseDate(review['createdAt']);
    final respondedAt = _parseDate(review['respondedAt']);
    final name = review['userName'] ?? review['userPhone'] ?? 'Client inconnu';
    final rating = (review['rating'] as num).toInt();
    
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          backgroundColor: Colors.primaries[name.length % Colors.primaries.length],
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    DateFormat('dd MMM yyyy', 'fr').format(date),
                    style: const TextStyle(color: AppTheme.secondaryTextColor, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              _buildStarRating(rating, size: 16),
              const SizedBox(height: 8),
              Text(
                review['comment'],
                style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, height: 1.4),
              ),
              const SizedBox(height: 12),
              if (review['ownerResponse'] != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(top: 8, bottom: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.primaryColor.withOpacity(0.1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.restaurant_menu, size: 14, color: AppTheme.primaryColor),
                          const SizedBox(width: 8),
                          Text(
                            'Réponse du restaurant',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: AppTheme.primaryColor.withOpacity(0.8),
                            ),
                          ),
                          const Spacer(),
                          if (respondedAt != null)
                            Text(
                              DateFormat('dd MMM yyyy', 'fr').format(respondedAt),
                              style: const TextStyle(color: AppTheme.secondaryTextColor, fontSize: 10),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        review['ownerResponse'],
                        style: const TextStyle(fontSize: 13, height: 1.4, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _showResponseDialog(context, review['id'], review['ownerResponse']),
                    icon: Icon(review['ownerResponse'] == null ? Icons.reply_rounded : Icons.edit_note_rounded, size: 16),
                    label: Text(review['ownerResponse'] == null ? 'Répondre' : 'Modifier la réponse'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      minimumSize: Size.zero,
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showResponseDialog(BuildContext context, String reviewId, String? currentResponse) {
    final controller = TextEditingController(text: currentResponse);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(currentResponse == null ? 'Répondre à l\'avis' : 'Modifier la réponse'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Écrivez votre réponse ici...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                final auth = Provider.of<AuthProvider>(context, listen: false);
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);
                
                await DatabaseService(restaurantId: auth.restaurantId ?? 'default')
                    .addReviewResponse(reviewId, controller.text.trim());
                
                if (mounted) {
                  navigator.pop();
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Réponse enregistrée avec succès'), backgroundColor: Colors.green),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
            child: const Text('Enregistrer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildStarRating(int rating, {double size = 20}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Icon(
          index < rating ? Icons.star_rounded : Icons.star_outline_rounded,
          color: Colors.amber,
          size: size,
        );
      }),
    );
  }

  DateTime _parseDate(dynamic date) {
    if (date == null) return DateTime.now();
    if (date is DateTime) return date;
    if (date is String) return DateTime.parse(date);
    return DateTime.now();
  }
}

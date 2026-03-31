import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'package:intl/intl.dart';
import 'package:restaurant_dashboard/models/promotion.dart';
import 'package:restaurant_dashboard/services/promotion_api_service.dart';

class CreatePromotionScreen extends StatefulWidget {
  const CreatePromotionScreen({super.key});

  @override
  State<CreatePromotionScreen> createState() => _CreatePromotionScreenState();
}

class _CreatePromotionScreenState extends State<CreatePromotionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _discountValueController = TextEditingController();
  final _minOrderController = TextEditingController(text: '0');
  
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 7));
  bool _isLoading = false;
  bool _isBirthdayPromo = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _discountValueController.dispose();
    _minOrderController.dispose();
    super.dispose();
  }

  Future<void> _createPromotion() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final auth = context.read<AuthProvider>();
      
      final promotion = Promotion(
        id: '', 
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        discountValue: double.parse(_discountValueController.text),
        discountType: 'percentage',
        minOrderAmount: double.parse(_minOrderController.text),
        startDate: _startDate,
        endDate: _endDate,
        isActive: true,
        isBirthdayPromo: _isBirthdayPromo,
        targetItems: [],
      );

      await PromotionApiService.createPromotion(auth.restaurantId, promotion);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Promotion créée avec succès !')),
        );
        Navigator.pop(context);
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
      appBar: AppBar(
        title: const Text('Nouvelle Promotion'),
        backgroundColor: Colors.transparent, // Fix for dark mode
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Détails de la promotion'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Titre de la promotion',
                  hintText: 'ex: Happy Hour, Black Friday...',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v!.isEmpty ? 'Requis' : null,
              ),
              const SizedBox(height: 16),
              TextFormField( // Added
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'ex: Profitez de 20% sur tout le menu pizza !',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _discountValueController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Réduction (%)',
                        hintText: 'ex: 20',
                        suffixText: '%',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Requis';
                        final n = double.tryParse(v);
                        if (n == null || n <= 0 || n > 100) return 'Invalide';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _minOrderController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Montant Min. (FCFA)',
                        hintText: 'ex: 5000',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              _buildSectionTitle('Type d\'offre'),
              SwitchListTile(
                title: const Text('Offre Anniversaire 🎂'),
                subtitle: const Text('Cette promotion s\'appliquera uniquement le jour de l\'anniversaire du client.'),
                value: _isBirthdayPromo,
                onChanged: (val) => setState(() => _isBirthdayPromo = val),
                activeColor: AppTheme.primaryColor,
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 32),
              _buildSectionTitle('Validité'),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Début de la promotion'),
                subtitle: Text(DateFormat('dd/MM/yyyy - HH:mm').format(_startDate)),
                trailing: const Icon(Icons.edit_calendar),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _startDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null && mounted) {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(_startDate),
                    );
                    if (time != null && mounted) {
                      setState(() {
                         _startDate = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                      });
                    }
                  }
                },
              ),
              ListTile(
                title: const Text('Fin de la promotion'),
                subtitle: Text(DateFormat('dd/MM/yyyy - HH:mm').format(_endDate)),
                trailing: const Icon(Icons.edit_calendar),
                onTap: () async {
                   final date = await showDatePicker(
                    context: context,
                    initialDate: _endDate,
                    firstDate: _startDate.subtract(const Duration(minutes: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null && mounted) {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(_endDate),
                    );
                    if (time != null && mounted) {
                      setState(() {
                         _endDate = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                      });
                    }
                  }
                },
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _createPromotion,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white) 
                    : const Text('CRÉER LA PROMOTION'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }
}

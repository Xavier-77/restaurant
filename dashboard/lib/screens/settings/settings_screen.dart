import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_dashboard/providers/app_config_provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'package:restaurant_dashboard/services/api_service.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:geolocator/geolocator.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Local state for demonstration - in a real app, these would come from a RestaurantProvider
  late TextEditingController _nameController;
  late TextEditingController _addressController;

  @override
  void initState() {
    super.initState();
    final config = context.read<AppConfigProvider>();
    _nameController = TextEditingController(text: config.restaurantName);
    _addressController = TextEditingController(text: config.address);
    
    _nameController.addListener(() => config.updateRestaurantName(_nameController.text));
    _addressController.addListener(() => config.updateAddress(_addressController.text));
  }

  Future<void> _pickLogo() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );

    if (result != null && mounted) {
      context.read<AppConfigProvider>().updateLogo(result.files.first.bytes);
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled;
      LocationPermission permission;

      // Robust check for service
      try {
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
      } catch (e) {
        // On some web environments, this might throw if not fully restarted
        serviceEnabled = true; 
      }

      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Les services de localisation sont désactivés.')),
          );
        }
        return;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Permissions de localisation refusées.')),
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Les permissions de localisation sont définitivement refusées.')),
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      if (mounted) {
        final config = context.read<AppConfigProvider>();
        await config.updateLatitude(position.latitude);
        await config.updateLongitude(position.longitude);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Position mise à jour avec succès !')),
        );
      }
    } on MissingPluginException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur : Redémarrage COMPLET du projet nécessaire (arrêtez et relancez flutter run).'),
            duration: Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la détection : $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfigProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, config),
          const SizedBox(height: 32),
          
          _buildSection(
            context,
            title: 'Profil du Restaurant',
            icon: Icons.storefront_outlined,
            children: [
              _buildTextField(
                label: 'Nom du restaurant',
                controller: _nameController,
                icon: Icons.edit_outlined,
              ),
              const SizedBox(height: 20),
              _buildTextField(
                label: 'Adresse',
                controller: _addressController,
                icon: Icons.location_on_outlined,
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Coordonnées GPS', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppTheme.secondaryTextColor)),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Theme.of(context).dividerColor),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.map_outlined, color: AppTheme.secondaryTextColor, size: 20),
                              const SizedBox(width: 12),
                              Text(
                                '${config.latitude.toStringAsFixed(6)}, ${config.longitude.toStringAsFixed(6)}',
                                style: const TextStyle(fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: _getCurrentLocation,
                    icon: const Icon(Icons.my_location, size: 18),
                    label: const Text('Détecter'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      backgroundColor: Colors.blue.withOpacity(0.1),
                      foregroundColor: Colors.blue,
                      elevation: 0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildLogoPlaceholder(context, config),
            ],
          ),
          
          const SizedBox(height: 32),
          
          _buildSection(
            context,
            title: 'Opérations',
            icon: Icons.settings_applications_outlined,
            children: [
              _buildSwitchTile(
                title: 'Statut du restaurant',
                subtitle: config.isRestaurantOpen ? 'Ouvert - Accepte les commandes' : 'Fermé - Commandes bloquées',
                value: config.isRestaurantOpen,
                onChanged: (val) => config.updateRestaurantStatus(val),
                activeColor: Colors.green,
              ),
              const Divider(height: 32),
              _buildSliderTile(
                title: 'Temps de préparation',
                subtitle: '${config.prepTime.toInt()} min',
                value: config.prepTime,
                onChanged: (val) => config.updatePrepTime(val),
                min: 5,
                max: 60,
              ),
              const Divider(height: 32),
              _buildNumberField(
                label: 'Objectif de revenus quotidiens (FCFA)',
                value: config.dailyRevenueGoal,
                onChanged: (val) => config.updateDailyRevenueGoal(double.parse(val)),
                icon: Icons.track_changes_rounded,
              ),
            ],
          ),
          
          const SizedBox(height: 32),
          
          _buildSection(
            context,
            title: 'Apparence & Interface',
            icon: Icons.palette_outlined,
            children: [
              _buildLanguageSelector(context, config),
              const Divider(height: 32),
              _buildThemeToggle(context, config, isDark),
              const Divider(height: 32),
              _buildSwitchTile(
                title: 'Backend Spring Boot (Bêta)',
                subtitle: config.useApi ? 'Utilise l\'API Spring Boot pour les menus et commandes' : 'Utilise Firebase (Mode actuel)',
                value: config.useApi,
                onChanged: (val) => config.setUseApi(val),
                activeColor: Colors.blue,
              ),
            ],
          ),
          
          
          const SizedBox(height: 40),
          
          Center(
            child: ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Paramètres enregistrés avec succès !')),
                );
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
              ),
              child: const Text('Enregistrer les modifications'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AppConfigProvider config) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          config.translate('settings'),
          style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Personnalisez le fonctionnement de votre établissement',
          style: TextStyle(
            color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  Widget _buildSection(BuildContext context, {required String title, required IconData icon, required List<Widget> children}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppTheme.primaryColor, size: 24),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({required String label, required TextEditingController controller, required IconData icon}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppTheme.secondaryTextColor)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: AppTheme.secondaryTextColor, size: 20),
            hintText: 'Entrez le ${label.toLowerCase()}',
          ),
        ),
      ],
    );
  }

  Widget _buildNumberField({required String label, required double value, required Function(String) onChanged, required IconData icon}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppTheme.secondaryTextColor)),
        const SizedBox(height: 8),
        TextField(
          controller: TextEditingController(text: value.toStringAsFixed(0)),
          keyboardType: TextInputType.number,
          onSubmitted: onChanged,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: AppTheme.secondaryTextColor, size: 20),
            hintText: 'Entrez le montant',
          ),
        ),
      ],
    );
  }

  Widget _buildLogoPlaceholder(BuildContext context, AppConfigProvider config) {
    final logoBytes = context.watch<AppConfigProvider>().logoBytes;
    
    return Row(
      children: [
        GestureDetector(
          onTap: _pickLogo,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: logoBytes != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(logoBytes, fit: BoxFit.cover),
                  )
                : (config.logoUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(ApiService.buildImageUrl(config.logoUrl!), fit: BoxFit.cover),
                      )
                    : const Center(
                        child: Icon(Icons.add_photo_alternate_outlined, color: AppTheme.secondaryTextColor),
                      )),
          ),
        ),
        const SizedBox(width: 20),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Logo du Restaurant', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
              'Format recommandé: PNG ou JPG, min 512x512px',
              style: TextStyle(color: AppTheme.secondaryTextColor, fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _pickLogo,
              child: const Text('Modifier le logo'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required Color activeColor,
  }) {
    return SwitchListTile(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(color: AppTheme.secondaryTextColor, fontSize: 13)),
      value: value,
      onChanged: onChanged,
      activeColor: activeColor,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildSliderTile({
    required String title,
    required String subtitle,
    required double value,
    required ValueChanged<double> onChanged,
    required double min,
    required double max,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(subtitle, style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
          ],
        ),
        Slider(
          value: value,
          onChanged: onChanged,
          min: min,
          max: max,
          activeColor: AppTheme.primaryColor,
        ),
      ],
    );
  }

  Widget _buildLanguageSelector(BuildContext context, AppConfigProvider config) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Langue de l\'interface', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('Choisissez votre langue préférée', style: TextStyle(color: AppTheme.secondaryTextColor, fontSize: 13)),
          ],
        ),
        DropdownButton<String>(
          value: config.locale.languageCode,
          underline: const SizedBox(),
          items: const [
            DropdownMenuItem(value: 'fr', child: Text('Français')),
            DropdownMenuItem(value: 'en', child: Text('English')),
          ],
          onChanged: (val) {
            if (val != null) config.setLocale(Locale(val));
          },
        ),
      ],
    );
  }

  Widget _buildThemeToggle(BuildContext context, AppConfigProvider config, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mode Sombre', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('Activer ou désactiver le thème sombre', style: TextStyle(color: AppTheme.secondaryTextColor, fontSize: 13)),
          ],
        ),
        Switch(
          value: isDark,
          onChanged: (val) => config.toggleTheme(),
          activeColor: AppTheme.primaryColor,
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:restaurant_dashboard/models/menu_item.dart';
import 'package:restaurant_dashboard/services/database_service.dart';
import 'package:restaurant_dashboard/services/api_service.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'package:restaurant_dashboard/providers/app_config_provider.dart';

class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  State<MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<MenuManagementScreen> {
  late DatabaseService _db;
  String _selectedCategory = 'Tous';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final config = Provider.of<AppConfigProvider>(context, listen: false);
    _db = DatabaseService(restaurantId: auth.restaurantId ?? 'default');
  }

  void _showAddEditDialog(List<String> categories, [MenuItem? item]) async {
    await showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (context) => _AddEditMenuDialog(
        item: item, 
        categories: categories.where((c) => c != 'Tous').toList(),
        db: _db,
        onSave: (newItem) async {
          if (item == null) {
            await _db.addMenuItem(newItem);
          } else {
            await _db.updateMenuItem(newItem);
          }
        }
      ),
    );
    // Refresh UI after dialog closes
    if (mounted) setState(() {});
  }

  void _showCategoryManagementDialog(List<String> currentCategories) async {
    await showDialog(
      context: context,
      builder: (context) => _CategoryManagementDialog(
        currentCategories: currentCategories.where((c) => c != 'Tous').toList(),
        onAdd: (name) async => await _db.addCategory(name),
        onDelete: (name) async => await _db.deleteCategory(name),
      ),
    );
    // Refresh UI after dialog closes
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>>(
      stream: _db.getCategories(),
      builder: (context, categorySnapshot) {
        if (categorySnapshot.connectionState == ConnectionState.waiting) {
           return const Center(child: SpinKitPulse(color: AppTheme.primaryColor));
        }

        final List<String> categories = <String>['Tous', ...(categorySnapshot.data ?? <String>[])];
        
        // Ensure selected category still exists, otherwise reset to 'Tous'
        if (!categories.contains(_selectedCategory)) {
          _selectedCategory = 'Tous';
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gestion du Menu',
                      style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Gérez vos plats et catégories',
                      style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7), fontSize: 16),
                    ),
                  ],
                ),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _showCategoryManagementDialog(categories),
                      icon: const Icon(Icons.category_outlined, size: 20),
                      label: const Text('Gérer les catégories'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: () => _showAddEditDialog(categories),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Ajouter un plat'),
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      onPressed: () => setState(() {}),
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Rafraîchir',
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 32),
            _buildCategoryTabs(categories),
            const SizedBox(height: 24),
            Expanded(
              child: StreamBuilder<List<MenuItem>>(
                stream: _db.getMenuItems(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: SpinKitPulse(color: AppTheme.primaryColor));
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  final items = snapshot.data ?? [];
                  
                  if (_selectedCategory == 'Tous') {
                    // Group items by category
                    Map<String, List<MenuItem>> groupedItems = {};
                    for (var cat in categories) {
                      if (cat == 'Tous') continue;
                      groupedItems[cat] = items.where((i) => i.category == cat).toList();
                    }
                    // Also handle items with categories not in the main list or empty
                    var otherItems = items.where((i) => !categories.contains(i.category) && i.category != 'Tous').toList();
                    if (otherItems.isNotEmpty) {
                      groupedItems['Autres'] = otherItems;
                    }

                    return ListView.builder(
                      itemCount: groupedItems.keys.length,
                      itemBuilder: (context, index) {
                        String category = groupedItems.keys.elementAt(index);
                        List<MenuItem> categoryItems = groupedItems[category]!;
                        if (categoryItems.isEmpty) return const SizedBox.shrink();

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16.0),
                              child: Text(
                                category,
                                style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                              ),
                            ),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                crossAxisSpacing: 24,
                                mainAxisSpacing: 24,
                                childAspectRatio: 0.75,
                              ),
                              itemCount: categoryItems.length,
                              itemBuilder: (context, idx) {
                                final item = categoryItems[idx];
                                return _MenuCard(
                                  item: item,
                                  onEdit: () => _showAddEditDialog(categories, item),
                                  onDelete: () async {
                                    await _db.deleteMenuItem(item.id);
                                    if (mounted) setState(() {});
                                  },
                                  onToggleAvailability: (val) async {
                                    await _db.updateMenuItem(item.copyWith(available: val));
                                    if (mounted) setState(() {});
                                  },
                                );
                              },
                            ),
                          ],
                        );
                      },
                    );
                  }

                  final filteredItems = items.where((item) => item.category == _selectedCategory).toList();
                  
                  if (filteredItems.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.restaurant_menu_rounded, size: 60, color: Theme.of(context).disabledColor),
                          const SizedBox(height: 16),
                          Text(
                            'Aucun plat trouvé dans cette catégorie.',
                            style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 16),
                          ),
                        ],
                      ),
                    );
                  }

                  return GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 24,
                      mainAxisSpacing: 24,
                      childAspectRatio: 0.75,
                    ),
                    itemCount: filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      return _MenuCard(
                        item: item,
                        onEdit: () => _showAddEditDialog(categories, item),
                        onDelete: () async {
                          await _db.deleteMenuItem(item.id);
                          if (mounted) setState(() {});
                        },
                        onToggleAvailability: (val) async {
                          await _db.updateMenuItem(item.copyWith(available: val));
                          if (mounted) setState(() {});
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      }
    );
  }

  Widget _buildCategoryTabs(List<String> categories) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((cat) {
          final isSelected = _selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ChoiceChip(
              label: Text(cat),
              selected: isSelected,
              onSelected: (val) => setState(() => _selectedCategory = cat),
              backgroundColor: Theme.of(context).cardColor,
              selectedColor: Theme.of(context).primaryColor.withOpacity(0.1),
              labelStyle: TextStyle(
                color: isSelected ? Theme.of(context).primaryColor : Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: isSelected ? Theme.of(context).primaryColor : Theme.of(context).dividerColor),
              ),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _CategoryManagementDialog extends StatefulWidget {
  final List<String> currentCategories;
  final Future<void> Function(String) onAdd;
  final Future<void> Function(String) onDelete;

  const _CategoryManagementDialog({
    required this.currentCategories,
    required this.onAdd,
    required this.onDelete,
  });

  @override
  State<_CategoryManagementDialog> createState() => _CategoryManagementDialogState();
}

class _CategoryManagementDialogState extends State<_CategoryManagementDialog> {
  final _controller = TextEditingController();
  late List<String> _categories;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _categories = List.from(widget.currentCategories);
  }

  Future<void> _handleAdd() async {
    if (_controller.text.isNotEmpty) {
      final name = _controller.text.trim();
      setState(() => _isLoading = true);
      try {
        await widget.onAdd(name);
        setState(() {
          if (!_categories.contains(name)) {
            _categories.add(name);
            _categories.sort();
          }
        });
        _controller.clear();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur: ${e.toString()}')),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleDelete(String name) async {
    setState(() => _isLoading = true);
    try {
      await widget.onDelete(name);
      setState(() {
        _categories.remove(name);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gérer les Catégories',
              style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: 'Nouvelle catégorie...',
                      filled: true,
                      fillColor: Theme.of(context).scaffoldBackgroundColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    onSubmitted: (_) => _handleAdd(),
                  ),
                ),
                const SizedBox(width: 12),
                _isLoading 
                  ? const SizedBox(height: 40, width: 40, child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator(strokeWidth: 2)))
                  : IconButton.filled(
                      onPressed: _handleAdd,
                      icon: const Icon(Icons.add),
                      style: IconButton.styleFrom(backgroundColor: AppTheme.primaryColor),
                    ),
              ],
            ),
            const SizedBox(height: 24),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _categories.map((cat) => Chip(
                    label: Text(cat),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: _isLoading ? null : () => _handleDelete(cat),
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    side: BorderSide(color: Theme.of(context).dividerColor),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  )).toList(),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Fermer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final MenuItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Function(bool) onToggleAvailability;

  const _MenuCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleAvailability,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: 'CFA ', decimalDigits: 0);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: AppTheme.softShadow(Theme.of(context).brightness),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  child: Hero(
                    tag: item.id,
                    child: Image.network(
                      ApiService.buildImageUrl(item.imageUrl),
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.image_not_supported_outlined, color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.5), size: 30),
                              const SizedBox(height: 4),
                              FittedBox(child: Text('Image non disponible', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.5), fontSize: 10))),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 8, color: item.available ? Colors.green : Colors.red),
                        const SizedBox(width: 6),
                        Text(
                          item.available ? 'Disponible' : 'Épuisé',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: item.available ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (item.trackStock)
                  Positioned(
                    bottom: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined, 
                            size: 12, 
                            color: item.stockQuantity <= item.lowStockThreshold ? Colors.orange : Colors.white
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Stock: ${item.stockQuantity}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: item.stockQuantity <= item.lowStockThreshold ? Colors.orange : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7), fontSize: 13),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          currencyFormat.format(item.price),
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).primaryColor,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ActionButton(icon: Icons.edit_outlined, color: Colors.blue, onTap: onEdit),
                        const SizedBox(width: 8),
                        _ActionButton(icon: Icons.delete_outline_rounded, color: Colors.red, onTap: onDelete),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}

class _AddEditMenuDialog extends StatefulWidget {
  final MenuItem? item;
  final List<String> categories;
  final DatabaseService db;
  final Future<void> Function(MenuItem) onSave;

  const _AddEditMenuDialog({this.item, required this.categories, required this.db, required this.onSave});

  @override
  State<_AddEditMenuDialog> createState() => _AddEditMenuDialogState();
}

class _AddEditMenuDialogState extends State<_AddEditMenuDialog> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController(text: '0');
  final _thresholdController = TextEditingController(text: '5');
  bool _trackStock = false;
  late String _category;
  String _imageUrl = '';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _category = widget.categories.isNotEmpty ? widget.categories.first : 'Autre';
    
    if (widget.item != null) {
      _nameController.text = widget.item!.name;
      _descController.text = widget.item!.description;
      _priceController.text = widget.item!.price.toString();
      _stockController.text = widget.item!.stockQuantity.toString();
      _thresholdController.text = widget.item!.lowStockThreshold.toString();
      _trackStock = widget.item!.trackStock;
      _category = widget.item!.category;
      _imageUrl = widget.item!.imageUrl;
    }
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null && result.files.first.bytes != null) {
      setState(() => _isLoading = true);
      try {
        final url = await widget.db.uploadImage(
          result.files.first.bytes!,
          '${DateTime.now().millisecondsSinceEpoch}_${result.files.first.name}',
        );
        setState(() => _imageUrl = url);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image uploadée avec succès !'), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur upload: ${e.toString()}')),
          );
        }
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        width: 600,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.item == null ? 'Ajouter un nouveau plat' : 'Modifier le plait',
                style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),
              GestureDetector(
                onTap: _isLoading ? null : _pickImage,
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).dividerColor),
                    image: _imageUrl.isNotEmpty ? DecorationImage(image: NetworkImage(ApiService.buildImageUrl(_imageUrl)), fit: BoxFit.cover) : null,
                  ),
                  child: _isLoading
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const CircularProgressIndicator(),
                              const SizedBox(height: 16),
                              Text(
                                'Upload en cours...',
                                style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                              ),
                            ],
                          ),
                        )
                      : _imageUrl.isEmpty
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_outlined, size: 40, color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.5)),
                                const SizedBox(height: 12),
                                Text('Cliquez pour télécharger une image (optionnel)', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.5))),
                              ],
                            )
                          : null,
                ),
              ),
              const SizedBox(height: 24),
              _buildFieldLabel('Nom du plat'),
              TextField(controller: _nameController, decoration: const InputDecoration(hintText: 'ex. Pizza Margherita')),
              const SizedBox(height: 20),
              _buildFieldLabel('Description'),
              TextField(controller: _descController, decoration: const InputDecoration(hintText: 'Décrivez votre plat...'), maxLines: 3),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel('Prix (FCFA)'),
                        TextField(
                          controller: _priceController,
                          decoration: const InputDecoration(hintText: '0.00', prefixText: 'CFA '),
                          keyboardType: TextInputType.number,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel('Catégorie'),
                        DropdownButtonFormField<String>(
                          value: widget.categories.contains(_category) ? _category : null,
                          hint: const Text('Sélectionner'),
                          items: widget.categories
                              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (val) => setState(() => _category = val!),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.inventory_2_outlined, size: 20),
                            const SizedBox(width: 12),
                            _buildFieldLabel('Suivre le stock'),
                          ],
                        ),
                        Switch(
                          value: _trackStock,
                          onChanged: (val) => setState(() => _trackStock = val),
                        ),
                      ],
                    ),
                    if (_trackStock) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildFieldLabel('Quantité en stock'),
                                TextField(
                                  controller: _stockController,
                                  decoration: const InputDecoration(hintText: '0'),
                                  keyboardType: TextInputType.number,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildFieldLabel('Seuil d\'alerte'),
                                TextField(
                                  controller: _thresholdController,
                                  decoration: const InputDecoration(hintText: '5'),
                                  keyboardType: TextInputType.number,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Annuler', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7))),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _isLoading
                        ? null
                        : () async {
                            if (_nameController.text.isEmpty || _priceController.text.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez remplir les champs obligatoires')));
                              return;
                            }
                            setState(() => _isLoading = true);
                            try {
                              final newItem = MenuItem(
                                id: widget.item?.id ?? '',
                                name: _nameController.text,
                                description: _descController.text,
                                price: double.tryParse(_priceController.text) ?? 0,
                                category: _category,
                                imageUrl: _imageUrl,
                                available: widget.item?.available ?? true,
                                stockQuantity: int.tryParse(_stockController.text) ?? 0,
                                lowStockThreshold: int.tryParse(_thresholdController.text) ?? 5,
                                trackStock: _trackStock,
                              );
                              await widget.onSave(newItem);
                              if (mounted) Navigator.pop(context);
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Erreur: ${e.toString()}')),
                                );
                              }
                            } finally {
                              if (mounted) setState(() => _isLoading = false);
                            }
                          },
                    child: _isLoading 
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Enregistrer le plat'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4),
      child: Text(
        label,
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Theme.of(context).textTheme.bodyLarge?.color),
      ),
    );
  }
}

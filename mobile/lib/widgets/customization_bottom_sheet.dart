import 'package:flutter/material.dart';
import 'package:restaurant_mobile/models/menu_item.dart';
import 'package:restaurant_mobile/models/customization_option.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_mobile/theme.dart';

class CustomizationBottomSheet extends StatefulWidget {
  final MenuItem item;
  final Function(List<CustomizationOption>) onConfirm;

  const CustomizationBottomSheet({
    super.key,
    required this.item,
    required this.onConfirm,
  });

  @override
  State<CustomizationBottomSheet> createState() => _CustomizationBottomSheetState();
}

class _CustomizationBottomSheetState extends State<CustomizationBottomSheet> {
  final List<CustomizationOption> _selectedOptions = [];

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfigProvider>();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.name,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Personnalisez votre plat',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: widget.item.customizationOptions.length,
              itemBuilder: (context, index) {
                final option = widget.item.customizationOptions[index];
                final isSelected = _selectedOptions.any((o) => o.name == option.name);

                return CheckboxListTile(
                  title: Text(option.name),
                  subtitle: Text('+ ${option.price} ${config.translate('currency')}'),
                  value: isSelected,
                  activeColor: AppTheme.primaryColor,
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _selectedOptions.add(option);
                      } else {
                        _selectedOptions.removeWhere((o) => o.name == option.name);
                      }
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                widget.onConfirm(_selectedOptions);
                Navigator.pop(context);
              },
              child: Text(
                'Ajouter au panier (${_calculateTotal()} ${config.translate('currency')})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  double _calculateTotal() {
    double optionsTotal = _selectedOptions.fold(0, (sum, opt) => sum + opt.price);
    return widget.item.price + optionsTotal;
  }
}

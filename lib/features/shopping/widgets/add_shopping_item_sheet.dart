import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/providers/sofra_app_provider.dart';
import '../../pantry/data/ingredient_catalog.dart';

/// Bottom sheet for manually adding an item to the shopping list with
/// normalized `ingredientKey` matching `IngredientCatalog` and optional `amountNote`.
class AddShoppingItemSheet extends StatefulWidget {
  const AddShoppingItemSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusLarge),
        ),
      ),
      builder: (_) => const AddShoppingItemSheet(),
    );
  }

  @override
  State<AddShoppingItemSheet> createState() => _AddShoppingItemSheetState();
}

class _AddShoppingItemSheetState extends State<AddShoppingItemSheet> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  CatalogIngredient? _selectedCatalog;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  List<CatalogIngredient> get _suggestions {
    final q = _nameController.text.trim().toLowerCase();
    final qNorm = IngredientCatalog.normalizeKey(q);
    if (q.isEmpty) {
      return IngredientCatalog.items.take(12).toList();
    }
    return IngredientCatalog.items
        .where(
          (item) =>
              item.name.toLowerCase().contains(q) ||
              item.ingredientKey.contains(qNorm) ||
              item.category.toLowerCase().contains(q),
        )
        .take(10)
        .toList();
  }

  Future<void> _submit() async {
    final rawName = _nameController.text.trim();
    if (rawName.isEmpty) return;

    final matched = _selectedCatalog ?? IngredientCatalog.findMatch(rawName);
    final key = matched?.ingredientKey ?? IngredientCatalog.normalizeKey(rawName);
    if (key.isEmpty) return;

    setState(() => _isSaving = true);
    await context.read<SofraAppProvider>().addManualShoppingItem(
          ingredientKey: key,
          name: rawName,
          amountNote: _amountController.text.trim(),
        );

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$rawName alışveriş listesine eklendi.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SofraAppProvider>();
    final existingKeys =
        provider.shoppingItems.map((i) => i.ingredientKey).toSet();
    final suggestions = _suggestions;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Listeye Ürün Ekle',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Product Name Input
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() => _selectedCatalog = null),
                decoration: InputDecoration(
                  hintText: 'Ürün ara veya yaz (Örn: Sıvı Krema, Limon)...',
                  prefixIcon: const Icon(
                    Icons.shopping_bag_outlined,
                    color: AppColors.textMuted,
                    size: 20,
                  ),
                  suffixIcon: _nameController.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _nameController.clear();
                            setState(() => _selectedCatalog = null);
                          },
                          icon: const Icon(Icons.clear_rounded, size: 18),
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.surface,
                ),
              ),
              const SizedBox(height: 12),

              // Amount Note Input (maxLength: 80 per Firestore rule)
              TextField(
                controller: _amountController,
                maxLength: 80,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  hintText: 'Miktar notu (Opsiyonel · Örn: 200 ml, 2 adet)',
                  prefixIcon: Icon(
                    Icons.scale_outlined,
                    color: AppColors.textMuted,
                    size: 20,
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                  counterText: '',
                ),
              ),
              const SizedBox(height: 14),

              // Catalog Quick Suggestions
              if (suggestions.isNotEmpty) ...[
                const Text(
                  'Katalogdan Hızlı Seçim',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: suggestions.map((item) {
                    final isSelected =
                        _selectedCatalog?.ingredientKey == item.ingredientKey;
                    final inList = existingKeys.contains(item.ingredientKey);
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCatalog = item;
                          _nameController.text = item.name;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : inList
                                  ? AppColors.goldSoft
                                  : AppColors.surface,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusPill),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : inList
                                    ? AppColors.goldBorder
                                    : AppColors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.name,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? Colors.white
                                    : inList
                                        ? AppColors.goldDark
                                        : AppColors.textPrimary,
                              ),
                            ),
                            if (inList && !isSelected) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: AppColors.goldDark,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
              ],

              ElevatedButton.icon(
                onPressed: _isSaving || _nameController.text.trim().isEmpty
                    ? null
                    : _submit,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_rounded, size: 20),
                label: const Text('Listeye Ekle'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

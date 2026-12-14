import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/providers/sofra_app_provider.dart';
import '../data/ingredient_catalog.dart';

/// Bottom sheet allowing the user to pick from the normalized recipe-matched
/// ingredient catalog or type any custom ingredient name.
class AddPantryItemSheet extends StatefulWidget {
  const AddPantryItemSheet({super.key});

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
      builder: (_) => const AddPantryItemSheet(),
    );
  }

  @override
  State<AddPantryItemSheet> createState() => _AddPantryItemSheetState();
}

class _AddPantryItemSheetState extends State<AddPantryItemSheet> {
  final _nameController = TextEditingController();
  CatalogIngredient? _selectedCatalog;
  String _selectedCategory = IngredientCatalog.categories.first;
  String _selectedStorage = IngredientCatalog.storageLocations.first;
  bool _isBasic = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  List<CatalogIngredient> get _filteredCatalog {
    final q = _nameController.text.trim().toLowerCase();
    final qNorm = IngredientCatalog.normalizeKey(q);
    if (q.isEmpty) {
      return IngredientCatalog.items.take(14).toList();
    }
    return IngredientCatalog.items.where((item) {
      return item.name.toLowerCase().contains(q) ||
          item.ingredientKey.contains(qNorm) ||
          item.category.toLowerCase().contains(q);
    }).take(12).toList();
  }

  void _selectCatalogItem(CatalogIngredient item) {
    setState(() {
      _selectedCatalog = item;
      _nameController.text = item.name;
      _selectedCategory = item.category;
      _selectedStorage = item.defaultStorage;
      _isBasic = item.isBasic;
    });
  }

  Future<void> _submit() async {
    final rawName = _nameController.text.trim();
    if (rawName.isEmpty) return;

    final matched = _selectedCatalog ?? IngredientCatalog.findMatch(rawName);
    final key = matched?.ingredientKey ?? IngredientCatalog.normalizeKey(rawName);
    if (key.isEmpty) return;

    setState(() => _isSaving = true);
    await context.read<SofraAppProvider>().addOrUpdatePantryItem(
          ingredientKey: key,
          name: rawName,
          category: _selectedCategory,
          storageLocation: _selectedStorage,
          isBasic: _isBasic,
          isAvailable: true,
        );

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$rawName kilerine eklendi.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existingKeys = context.watch<SofraAppProvider>().pantryByKey.keys.toSet();
    final suggestions = _filteredCatalog;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle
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
                  const Text(
                    'Kilere Malzeme Ekle',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Search / Name Field
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) {
                  setState(() {
                    _selectedCatalog = null;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Malzeme ara veya yaz (Örn: Sıvı Krema, Limon)...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.textMuted,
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

              // Quick Catalog Suggestions
              if (suggestions.isNotEmpty) ...[
                const Text(
                  'Tariflerle Uyumlu Hızlı Seçim',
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
                    final alreadyInPantry =
                        existingKeys.contains(item.ingredientKey);
                    return GestureDetector(
                      onTap: () => _selectCatalogItem(item),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : alreadyInPantry
                                  ? AppColors.successSoft
                                  : AppColors.surface,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusPill),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : alreadyInPantry
                                    ? AppColors.successBorder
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
                                    : alreadyInPantry
                                        ? AppColors.success
                                        : AppColors.textPrimary,
                              ),
                            ),
                            if (alreadyInPantry && !isSelected) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: AppColors.success,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],

              // Category Selector
              const Text(
                'Kategori',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: IngredientCatalog.categories.map((cat) {
                  final selected = _selectedCategory == cat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    selectedColor: AppColors.goldSoft,
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color: selected ? AppColors.goldBorder : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color:
                          selected ? AppColors.goldDark : AppColors.textPrimary,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = cat;
                        if (cat == 'Temel Malzemeler') {
                          _isBasic = true;
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Storage Location Selector
              const Text(
                'Saklama Yeri',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: IngredientCatalog.storageLocations.map((loc) {
                  final selected = _selectedStorage == loc;
                  return ChoiceChip(
                    label: Text(loc),
                    selected: selected,
                    selectedColor: AppColors.primarySoft,
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color: selected ? AppColors.primary : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color:
                          selected ? AppColors.primary : AppColors.textPrimary,
                    ),
                    onSelected: (_) => setState(() => _selectedStorage = loc),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),

              // Basic Staple Switch
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  border: Border.all(color: AppColors.border),
                ),
                child: SwitchListTile.adaptive(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                  title: const Text(
                    'Temel Mutfak Malzemesi',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Evde Var / Yok hızlı anahtar listesinde görünür',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _isBasic,
                  activeTrackColor: AppColors.primary,
                  onChanged: (val) => setState(() => _isBasic = val),
                ),
              ),
              const SizedBox(height: 16),

              // Submit Button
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
                label: const Text('Kilere Ekle'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

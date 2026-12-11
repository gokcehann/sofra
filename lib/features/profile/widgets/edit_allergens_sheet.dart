import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/providers/sofra_app_provider.dart';
import '../../auth/models/allergen_option.dart';

/// Bottom sheet allowing the user to update allergens (`users.allergens`, max 30)
/// using the exact normalized keys expected by `RecipeMatchingEngine`.
class EditAllergensSheet extends StatefulWidget {
  const EditAllergensSheet({super.key, required this.initialAllergens});

  final List<String> initialAllergens;

  static Future<void> show(
    BuildContext context, {
    required List<String> initialAllergens,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusLarge),
        ),
      ),
      builder: (_) => EditAllergensSheet(initialAllergens: initialAllergens),
    );
  }

  @override
  State<EditAllergensSheet> createState() => _EditAllergensSheetState();
}

class _EditAllergensSheetState extends State<EditAllergensSheet> {
  static const int _maxAllergens = 30;

  final _customController = TextEditingController();
  final Set<String> _selectedKeys = {};
  final Map<String, String> _customAllergens = {};
  bool _isSaving = false;

  int get _totalSelected => _selectedKeys.length + _customAllergens.length;

  @override
  void initState() {
    super.initState();
    final defaultKeys = AllergenOption.defaults.map((e) => e.key).toSet();
    for (final raw in widget.initialAllergens) {
      final key = AllergenOption.normalizeKey(raw);
      if (key.isEmpty) continue;
      if (defaultKeys.contains(key)) {
        _selectedKeys.add(key);
      } else {
        _customAllergens[key] = raw;
      }
    }
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _toggleKey(String key) {
    setState(() {
      if (_selectedKeys.contains(key)) {
        _selectedKeys.remove(key);
      } else if (_totalSelected < _maxAllergens) {
        _selectedKeys.add(key);
      }
    });
  }

  void _addCustom() {
    final label = _customController.text.trim();
    if (label.isEmpty) return;
    if (_totalSelected >= _maxAllergens) return;

    final key = AllergenOption.normalizeKey(label);
    if (key.isEmpty) return;

    final matched =
        AllergenOption.defaults.where((o) => o.key == key).firstOrNull;
    setState(() {
      if (matched != null) {
        _selectedKeys.add(matched.key);
      } else {
        _customAllergens[key] = label;
      }
      _customController.clear();
    });
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final combined = <String>[
      ..._selectedKeys,
      ..._customAllergens.keys,
    ].take(_maxAllergens).toList();

    await context.read<SofraAppProvider>().updateUserAllergens(combined);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Alerji filtreleri güncellendi! Tarifler buna göre yenilendi.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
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
                      'Alerjen & Hassasiyetler',
                      style: TextStyle(
                        fontSize: 18,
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
              const Text(
                'Seçtiğin malzemeleri içeren tarifler Tarifler sekmesinde otomatik filtrelenir.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),

              // Standard Allergen Chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...AllergenOption.defaults.map((opt) {
                    final selected = _selectedKeys.contains(opt.key);
                    return GestureDetector(
                      onTap: () => _toggleKey(opt.key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color:
                              selected ? AppColors.primary : AppColors.surface,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusPill),
                          border: Border.all(
                            color:
                                selected ? AppColors.primary : AppColors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(opt.emoji, style: const TextStyle(fontSize: 15)),
                            const SizedBox(width: 6),
                            Text(
                              opt.label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                            if (selected) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedKeys.clear();
                        _customAllergens.clear();
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: _totalSelected == 0
                            ? AppColors.goldSoft
                            : AppColors.surfaceMuted,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusPill),
                        border: Border.all(
                          color: _totalSelected == 0
                              ? AppColors.goldBorder
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('✨', style: TextStyle(fontSize: 15)),
                          const SizedBox(width: 6),
                          Text(
                            'Alerjim Yok',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _totalSelected == 0
                                  ? AppColors.goldDark
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              if (_customAllergens.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _customAllergens.entries.map((entry) {
                    return Chip(
                      label: Text(
                        entry.value,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                      backgroundColor: AppColors.primaryContainer,
                      deleteIcon: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                      onDeleted: () {
                        setState(() => _customAllergens.remove(entry.key));
                      },
                      side: BorderSide.none,
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 14),

              // Add Custom Sensitivity
              Container(
                padding: const EdgeInsets.fromLTRB(14, 5, 5, 5),
                decoration: BoxDecoration(
                  color: AppColors.surfaceRecessed,
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.add_circle_outline_rounded,
                      size: 19,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _customController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _addCustom(),
                        style: const TextStyle(fontSize: 13.5),
                        decoration: const InputDecoration(
                          hintText: 'Özel hassasiyet ekle (Örn: Çilek)',
                          hintStyle: TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                          filled: false,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 8),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ElevatedButton(
                      onPressed:
                          _totalSelected >= _maxAllergens ? null : _addCustom,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: const Text('Ekle', style: TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              ElevatedButton(
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Filtreleri Kaydet'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

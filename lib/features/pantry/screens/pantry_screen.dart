import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/pantry_item.dart';
import '../../../data/providers/sofra_app_provider.dart';
import '../ocr/receipt_scan_screen.dart';
import '../widgets/add_pantry_item_sheet.dart';

class PantryScreen extends StatefulWidget {
  const PantryScreen({super.key});

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'Tümü';
  String _selectedStorage = 'Tümü';
  bool _showStorageFilter = false;
  bool _basicsExpanded = true;
  final Set<String> _collapsedCategories = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openReceiptScanner() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ReceiptScanScreen(),
      ),
    );
  }

  Future<void> _deleteWithUndo(
    SofraAppProvider provider,
    PantryItem item,
  ) async {
    await provider.deletePantryItem(item);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${item.name} kilerden kaldırıldı.'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Geri Al',
            textColor: AppColors.gold,
            onPressed: () {
              provider.addOrUpdatePantryItem(
                ingredientKey: item.ingredientKey,
                name: item.name,
                category: item.category,
                storageLocation: item.storageLocation,
                isBasic: item.isBasic,
                isAvailable: true,
              );
            },
          ),
        ),
      );
  }

  bool _matchesFilters(PantryItem item, {bool ignoreCategory = false}) {
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      final matchesText = item.name.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q) ||
          item.storageLocation.toLowerCase().contains(q);
      if (!matchesText) return false;
    }
    if (!ignoreCategory &&
        _selectedCategory != 'Tümü' &&
        item.category != _selectedCategory) {
      return false;
    }
    if (_selectedStorage != 'Tümü' &&
        item.storageLocation != _selectedStorage) {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SofraAppProvider>();
    final allItems = provider.pantryItems;
    final allBasics = provider.basicPantryItems;
    final basicKeys = allBasics.map((b) => b.ingredientKey).toSet();
    final filteredBasics = allBasics
        .where(
          (i) => _matchesFilters(
            i,
            ignoreCategory: _selectedCategory == 'Tümü',
          ),
        )
        .toList();

    final nonBasics = allItems
        .where((i) => !i.isBasic && !basicKeys.contains(i.ingredientKey))
        .toList();
    final filteredNonBasics = nonBasics.where(_matchesFilters).toList();

    // Dynamic category chips based on current pantry items
    final categoryChips = <String>[
      'Tümü',
      ...{for (final item in nonBasics) item.category},
    ];

    final storageChips = <String>[
      'Tümü',
      ...{
        for (final item in [...allBasics, ...nonBasics]) item.storageLocation,
      },
    ];

    // Group filtered non-basic items by category
    final grouped = <String, List<PantryItem>>{};
    for (final item in filteredNonBasics) {
      grouped.putIfAbsent(item.category, () => []).add(item);
    }

    final allBasicsAvailable =
        allBasics.isNotEmpty && allBasics.every((i) => i.isAvailable);
    final matchedRecipeCount = provider.matchedRecipes.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 118),
          children: [
            // Header Title + Ready Counter Badge + Filter Toggle
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Sanal Kilerim',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  ),
                  child: Text(
                    '${provider.availablePantryCount} Hazır',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    setState(() => _showStorageFilter = !_showStorageFilter);
                  },
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _showStorageFilter || _selectedStorage != 'Tümü'
                          ? AppColors.primarySoft
                          : AppColors.surfaceRecessed,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.tune_rounded,
                      size: 20,
                      color: _showStorageFilter || _selectedStorage != 'Tümü'
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Action Buttons Row: Fiş Tara (OCR) + Manuel Ekle
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _openReceiptScanner,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.photo_camera_outlined, size: 20),
                    label: const Text(
                      'Fiş Tara (OCR)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => AddPantryItemSheet.show(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.surfaceRecessed,
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size(0, 52),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 21),
                    label: const Text(
                      'Manuel Ekle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Search Bar
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.surfaceRecessed,
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_rounded,
                    color: AppColors.textMuted,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() => _searchQuery = value.trim());
                      },
                      style: const TextStyle(fontSize: 14),
                      decoration: const InputDecoration(
                        hintText: 'Kilerde malzeme ara...',
                        hintStyle: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 14,
                        ),
                        filled: false,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      child: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Category Filter Chips
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categoryChips.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = categoryChips[index];
                  final selected = _selectedCategory == cat;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.gold : AppColors.surface,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusPill),
                        border: Border.all(
                          color:
                              selected ? AppColors.goldBorder : AppColors.border,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          cat,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Optional Storage Location Filter Bar
            if (_showStorageFilter) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: storageChips.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final loc = storageChips[index];
                    final selected = _selectedStorage == loc;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedStorage = loc),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primarySoft
                              : AppColors.surfaceMuted,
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
                            Icon(
                              Icons.place_outlined,
                              size: 13,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              loc,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Basic Kitchen Staples Card (Temel Mutfak Malzemeleri)
            if (filteredBasics.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  children: [
                    InkWell(
                      onTap: () {
                        setState(() => _basicsExpanded = !_basicsExpanded);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: AppColors.primarySoft,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.kitchen_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Temel Mutfak Malzemeleri',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Tarif eşleştirmesinde otomatik dahil edilir',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Tümü',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Transform.scale(
                                scale: 0.82,
                                child: Switch.adaptive(
                                  value: allBasicsAvailable,
                                  activeTrackColor: AppColors.primary,
                                  onChanged: (val) =>
                                      provider.setAllBasicPantryItems(val),
                                ),
                              ),
                              Icon(
                                _basicsExpanded
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_basicsExpanded) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1, color: AppColors.border),
                      ),
                      ...filteredBasics.map((item) {
                        return _BasicStapleRow(
                          item: item,
                          onToggle: () => provider.togglePantryItem(item),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Categorized Pantry Cards
            if (grouped.isEmpty && filteredBasics.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.kitchen_outlined,
                      size: 38,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Aramana uygun malzeme bulunamadı',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Yukarıdaki "Manuel Ekle" butonundan kilerine yeni malzeme ekleyebilirsin.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...grouped.entries.map((entry) {
                final category = entry.key;
                final items = entry.value;
                final isCollapsed = _collapsedCategories.contains(category);
                final availableInCat =
                    items.where((i) => i.isAvailable).length;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          onTap: () {
                            setState(() {
                              if (isCollapsed) {
                                _collapsedCategories.remove(category);
                              } else {
                                _collapsedCategories.add(category);
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: AppColors.surfaceRecessed,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _categoryIcon(category),
                                  size: 17,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  category,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceMuted,
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusPill,
                                  ),
                                ),
                                child: Text(
                                  '$availableInCat/${items.length}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                isCollapsed
                                    ? Icons.expand_more_rounded
                                    : Icons.expand_less_rounded,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                        if (!isCollapsed) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: items.map((item) {
                              return _PantryItemChip(
                                item: item,
                                onToggle: () => provider.togglePantryItem(item),
                                onDelete: () => _deleteWithUndo(provider, item),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),

            const SizedBox(height: 6),

            // Bottom Recipe Match Helper Banner -> switches MainShellScreen to tab 0
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: AppColors.gold,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Kiler Eşleşmesi',
                              style: TextStyle(
                                color: AppColors.goldSoft,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Bu malzemelerle $matchedRecipeCount tarif hazır!',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => provider.setTabIndex(0),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size(double.infinity, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Tarifleri Gör',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(width: 6),
                        Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static IconData _categoryIcon(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('sebze') || lower.contains('meyve')) {
      return Icons.eco_outlined;
    }
    if (lower.contains('süt') || lower.contains('kahvalt')) {
      return Icons.egg_outlined;
    }
    if (lower.contains('et') || lower.contains('protein')) {
      return Icons.restaurant_outlined;
    }
    if (lower.contains('bakliyat') || lower.contains('tahıl')) {
      return Icons.grain_rounded;
    }
    if (lower.contains('sos') || lower.contains('baharat')) {
      return Icons.local_dining_outlined;
    }
    return Icons.inventory_2_outlined;
  }
}

class _BasicStapleRow extends StatelessWidget {
  const _BasicStapleRow({
    required this.item,
    required this.onToggle,
  });

  final PantryItem item;
  final VoidCallback onToggle;

  String _emojiFor(String key) {
    return switch (key) {
      'zeytinyagi' => '🫒',
      'tuz' || 'karabiber' => '🧂',
      'pul_biber' || 'kekik' || 'nane' => '🌿',
      'su' => '💧',
      'domates_salcasi' => '🥫',
      'un' => '🌾',
      'sirke' => '🍶',
      'seker' => '🍬',
      _ => '🥄',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: item.isAvailable
                  ? AppColors.goldSoft
                  : AppColors.surfaceRecessed,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                _emojiFor(item.ingredientKey),
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: item.isAvailable
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                  ),
                ),
                Text(
                  item.storageLocation,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: item.isAvailable
                  ? AppColors.successSoft
                  : AppColors.errorSoft,
              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            ),
            child: Text(
              item.isAvailable ? 'Evde Var' : 'Evde Yok',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: item.isAvailable ? AppColors.success : AppColors.error,
              ),
            ),
          ),
          Transform.scale(
            scale: 0.82,
            child: Switch.adaptive(
              value: item.isAvailable,
              activeTrackColor: AppColors.primary,
              onChanged: (_) => onToggle(),
            ),
          ),
        ],
      ),
    );
  }
}

class _PantryItemChip extends StatelessWidget {
  const _PantryItemChip({
    required this.item,
    required this.onToggle,
    required this.onDelete,
  });

  final PantryItem item;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final available = item.isAvailable;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: available ? AppColors.surfaceMuted : AppColors.errorSoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        border: Border.all(
          color: available ? AppColors.border : AppColors.errorBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(11, 7, 4, 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: available ? AppColors.success : AppColors.error,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        item.name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: available
                              ? AppColors.textPrimary
                              : AppColors.error,
                          decoration:
                              available ? null : TextDecoration.lineThrough,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      available ? '(${item.storageLocation})' : '(Tükendi)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color:
                            available ? AppColors.textMuted : AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onDelete,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 5, 6, 5),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: available
                      ? AppColors.surfaceRecessed
                      : AppColors.errorBorder,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: available ? AppColors.textSecondary : AppColors.error,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

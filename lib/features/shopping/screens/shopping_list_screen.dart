import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/shopping_item.dart';
import '../../../data/providers/sofra_app_provider.dart';
import '../../pantry/data/ingredient_catalog.dart';
import '../widgets/add_shopping_item_sheet.dart';

class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _hideChecked = false;
  bool _isTransferring = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _resolveCategory(ShoppingItem item) {
    final match = IngredientCatalog.findMatch(item.ingredientKey) ??
        IngredientCatalog.findMatch(item.name);
    return match?.category ?? 'Genel';
  }

  String? _resolveRecipeTitle(SofraAppProvider provider, String? recipeId) {
    if (recipeId == null || recipeId.trim().isEmpty) return null;
    for (final recipe in provider.allRecipes) {
      if (recipe.id == recipeId) return recipe.title;
    }
    return null;
  }

  Future<void> _deleteWithUndo(
    SofraAppProvider provider,
    ShoppingItem item,
  ) async {
    await provider.deleteShoppingItem(item);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${item.name} listeden silindi.'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Geri Al',
            textColor: AppColors.gold,
            onPressed: () => provider.restoreShoppingItem(item),
          ),
        ),
      );
  }

  Future<void> _handleClearMenu(
    SofraAppProvider provider,
    int checkedCount,
    int totalCount,
  ) async {
    if (totalCount == 0) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusLarge),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                const Text(
                  'Listeyi Temizle',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (checkedCount > 0)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.goldSoft,
                      child: Icon(
                        Icons.check_circle_outline_rounded,
                        color: AppColors.goldDark,
                      ),
                    ),
                    title: Text(
                      'Sadece Alınanları Sil ($checkedCount ürün)',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      await provider.clearShoppingList(onlyChecked: true);
                    },
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.errorSoft,
                    child: Icon(
                      Icons.delete_sweep_outlined,
                      color: AppColors.error,
                    ),
                  ),
                  title: Text(
                    'Tüm Listeyi Temizle ($totalCount ürün)',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await provider.clearShoppingList(onlyChecked: false);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleTransferToPantry(SofraAppProvider provider) async {
    setState(() => _isTransferring = true);
    final transferredCount = await provider.transferCheckedToPantry();
    if (!mounted) return;
    setState(() => _isTransferring = false);

    if (transferredCount > 0) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '$transferredCount ürün kilerine aktarıldı! Tarif eşleşmeleri güncellendi.',
            ),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Kilerim',
              textColor: AppColors.gold,
              onPressed: () => provider.setTabIndex(1),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SofraAppProvider>();
    final allItems = provider.shoppingItems;
    final totalCount = allItems.length;
    final checkedCount = allItems.where((i) => i.isChecked).length;
    final remainingCount = totalCount - checkedCount;
    final progress = totalCount == 0 ? 0.0 : checkedCount / totalCount;
    final percent = (progress * 100).round();
    final allChecked = totalCount > 0 && checkedCount == totalCount;

    final filteredItems = allItems.where((item) {
      if (_hideChecked && item.isChecked) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final recipeTitle =
            (_resolveRecipeTitle(provider, item.sourceRecipeId) ?? '')
                .toLowerCase();
        final matches = item.name.toLowerCase().contains(q) ||
            item.amountNote.toLowerCase().contains(q) ||
            recipeTitle.contains(q);
        if (!matches) return false;
      }
      return true;
    }).toList();

    final grouped = <String, List<ShoppingItem>>{};
    for (final item in filteredItems) {
      final category = _resolveCategory(item);
      grouped.putIfAbsent(category, () => []).add(item);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                checkedCount > 0 ? 185 : 118,
              ),
              children: [
                // Header
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Alışveriş Listesi',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Progress & Overview Hero Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: const BoxDecoration(
                              color: AppColors.gold,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.shopping_bag_rounded,
                              color: AppColors.primary,
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Pazar & Market',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: remainingCount > 0
                                            ? AppColors.errorSoft
                                            : AppColors.successSoft,
                                        borderRadius: BorderRadius.circular(
                                          AppTheme.radiusPill,
                                        ),
                                      ),
                                      child: Text(
                                        remainingCount > 0
                                            ? '$remainingCount ürün kaldı'
                                            : 'Liste hazır',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: remainingCount > 0
                                              ? AppColors.error
                                              : AppColors.success,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '/ Toplam $totalCount ürün',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: () => AddShoppingItemSheet.show(context),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 42),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 19),
                            label: const Text(
                              'Ekle',
                              style: TextStyle(fontSize: 13.5),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusPill),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: AppColors.surfaceRecessed,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Tamamlanma: %$percent',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '$checkedCount Alındı',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Search Bar
                Container(
                  height: 46,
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
                          onChanged: (val) {
                            setState(() => _searchQuery = val.trim());
                          },
                          style: const TextStyle(fontSize: 14),
                          decoration: const InputDecoration(
                            hintText: 'Listede veya tariflerde ara...',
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
                const SizedBox(height: 10),

                // Utilities Row (Wrap prevents overflow on narrow screens)
                if (totalCount > 0) ...[
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: () =>
                            provider.setAllShoppingItemsChecked(!allChecked),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                allChecked
                                    ? Icons.deselect_rounded
                                    : Icons.select_all_rounded,
                                size: 17,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                allChecked ? 'Seçimi Kaldır' : 'Tümünü Seç',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          InkWell(
                            onTap: () {
                              setState(() => _hideChecked = !_hideChecked);
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _hideChecked
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 17,
                                    color: AppColors.goldDark,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _hideChecked
                                        ? 'Alınanları Göster'
                                        : 'Alınanları Gizle',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.goldDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => _handleClearMenu(
                              provider,
                              checkedCount,
                              totalCount,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.delete_sweep_outlined,
                                    size: 17,
                                    color: AppColors.error,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Temizle',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.error,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],

                // Empty State or Categorized Checklist
                if (totalCount == 0)
                  _EmptyShoppingState(
                    onAddTap: () => AddShoppingItemSheet.show(context),
                    onRecipesTap: () => provider.setTabIndex(0),
                  )
                else if (filteredItems.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.filter_list_off_rounded,
                          size: 34,
                          color: AppColors.textMuted,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Filtreye uygun ürün yok',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Arama metnini temizleyebilir veya alınan ürünleri tekrar gösterebilirsin.',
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
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 6,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: const BoxDecoration(
                                    color: AppColors.goldSoft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _categoryIcon(category),
                                    size: 14,
                                    color: AppColors.goldDark,
                                  ),
                                ),
                                const SizedBox(width: 8),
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
                                    color: AppColors.surfaceRecessed,
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusPill,
                                    ),
                                  ),
                                  child: Text(
                                    '${items.length} Ürün',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusCard,
                              ),
                              border: Border.all(color: AppColors.border),
                              boxShadow: AppTheme.cardShadow,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusCard,
                              ),
                              child: Column(
                                children: List.generate(items.length, (idx) {
                                  final item = items[idx];
                                  final recipeTitle = _resolveRecipeTitle(
                                    provider,
                                    item.sourceRecipeId,
                                  );
                                  return Column(
                                    children: [
                                      _ShoppingItemRow(
                                        item: item,
                                        recipeTitle: recipeTitle,
                                        onToggle: () =>
                                            provider.toggleShoppingItem(item),
                                        onDelete: () =>
                                            _deleteWithUndo(provider, item),
                                      ),
                                      if (idx < items.length - 1)
                                        const Divider(
                                          height: 1,
                                          indent: 16,
                                          endIndent: 16,
                                          color: AppColors.border,
                                        ),
                                    ],
                                  );
                                }),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),

            // Floating "Alınanları Kilere Aktar" CTA above bottom dock
            if (checkedCount > 0)
              Positioned(
                left: 20,
                right: 20,
                bottom: 98,
                child: ElevatedButton(
                  onPressed: _isTransferring
                      ? null
                      : () => _handleTransferToPantry(provider),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 54),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    elevation: 6,
                    shadowColor: AppColors.primary.withValues(alpha: 0.35),
                  ),
                  child: _isTransferring
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          children: [
                            const Icon(Icons.inventory_2_outlined, size: 21),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Alınanları Kilere Aktar ($checkedCount Ürün)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 20),
                          ],
                        ),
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
    if (lower.contains('temel')) {
      return Icons.kitchen_outlined;
    }
    return Icons.shopping_basket_outlined;
  }
}

class _ShoppingItemRow extends StatelessWidget {
  const _ShoppingItemRow({
    required this.item,
    required this.recipeTitle,
    required this.onToggle,
    required this.onDelete,
  });

  final ShoppingItem item;
  final String? recipeTitle;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final titleText = item.amountNote.trim().isNotEmpty
        ? '${item.name} (${item.amountNote.trim()})'
        : item.name;

    return Dismissible(
      key: ValueKey('shopping_${item.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        color: AppColors.errorSoft,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: AppColors.error,
        ),
      ),
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: item.isChecked
                      ? AppColors.primary
                      : AppColors.surfaceRecessed,
                  shape: BoxShape.circle,
                ),
                child: item.isChecked
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titleText,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight:
                            item.isChecked ? FontWeight.w500 : FontWeight.w700,
                        color: item.isChecked
                            ? AppColors.textMuted
                            : AppColors.textPrimary,
                        decoration:
                            item.isChecked ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (recipeTitle != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.goldSoft,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusPill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.restaurant_rounded,
                                  size: 11,
                                  color: AppColors.goldDark,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    '$recipeTitle için',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.goldDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (item.isChecked)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusPill,
                              ),
                            ),
                            child: const Text(
                              'Alındı',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: onDelete,
                tooltip: 'Sil',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyShoppingState extends StatelessWidget {
  const _EmptyShoppingState({
    required this.onAddTap,
    required this.onRecipesTap,
  });

  final VoidCallback onAddTap;
  final VoidCallback onRecipesTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: AppColors.goldSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shopping_cart_outlined,
              size: 28,
              color: AppColors.goldDark,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Alışveriş listen henüz boş',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tariflerdeki eksik malzemeleri tek tıkla ekleyebilir veya yukarıdan kendi ürünlerini girebilirsin.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onRecipesTap,
                  child: const Text('Tariflere Git'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: onAddTap,
                  child: const Text('Ürün Ekle'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

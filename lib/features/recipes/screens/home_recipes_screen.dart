import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/food_network_image.dart';
import '../../../data/providers/sofra_app_provider.dart';
import '../logic/recipe_matching_engine.dart';
import 'detailed_filter_screen.dart';
import 'recipe_detail_screen.dart';

/// Module 1 & 2 (Home Screen): Smart Recipe Discovery sorted by pantry match %.
/// Faithfully mirrors Stitch design `ana_sayfa_ak_ll_tarif_ke_fi_2`.
class HomeRecipesScreen extends StatefulWidget {
  const HomeRecipesScreen({super.key});

  @override
  State<HomeRecipesScreen> createState() => _HomeRecipesScreenState();
}

class _HomeRecipesScreenState extends State<HomeRecipesScreen> {
  final TextEditingController _searchController = TextEditingController();

  static const List<({String? key, String? emoji, String label})> _quickChips =
      [
    (key: null, emoji: null, label: 'Tümü'),
    (key: '15_dk_alti', emoji: '⚡', label: '15 dk altı'),
    (key: 'bol_protein', emoji: '💪', label: 'Bol Protein'),
    (key: 'tek_tava', emoji: '🍳', label: 'Tek Tava'),
    (key: 'airfryer', emoji: '🍟', label: 'Airfryer'),
    (key: 'firinsiz', emoji: '🚫', label: 'Fırınsız'),
    (key: 'ogrenci_dostu', emoji: '🎓', label: 'Öğrenci Dostu'),
    (key: 'vegan', emoji: '🌱', label: 'Vegan'),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openDetailedFilter(SofraAppProvider provider) async {
    final updated = await Navigator.of(context).push<RecipeFilterCriteria>(
      MaterialPageRoute(
        builder: (_) => DetailedFilterScreen(
          initialCriteria: provider.filterCriteria,
        ),
      ),
    );
    if (updated != null) {
      provider.applyFilterCriteria(updated);
    }
  }

  void _openRecipeDetail(RecipeMatchResult match) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RecipeDetailScreen(recipeId: match.recipe.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SofraAppProvider>();
    final matches = provider.matchedRecipes;
    final activeFilterCount = provider.filterCriteria.activeDetailedGroupCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            // Top App Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.soup_kitchen_rounded,
                        color: AppColors.gold,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kiler & Sofra',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            'Tarifler',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              provider.firestoreConnected
                                  ? 'Firebase Firestore canlı senkronizasyon aktif.'
                                  : 'Çevrimdışı yerel kiler önbelleği aktif.',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => provider.setTabIndex(4),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          provider.userProfile.displayName.isNotEmpty
                              ? provider.userProfile.displayName[0]
                                  .toUpperCase()
                              : 'Ş',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Pantry Hero Status + Headline
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successSoft,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusPill),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.kitchen_rounded,
                                  size: 15,
                                  color: AppColors.success,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Kilerinde ${provider.availablePantryCount} malzeme hazır',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.success,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => provider.setTabIndex(1),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusPill),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.goldSoft,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusPill),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Kilere Git',
                                  style: TextStyle(
                                    color: AppColors.goldDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 14,
                                  color: AppColors.goldDark,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Dolabındakilerle ne pişirelim?',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Eldeki malzemelere göre uyarlanan akıllı tarifler',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),

            // Search Input + Filter Trigger
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 16),
                      const Icon(
                        Icons.search_rounded,
                        color: AppColors.textMuted,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: provider.updateSearchQuery,
                          decoration: const InputDecoration(
                            hintText:
                                'Malzeme veya tarif ara (örn. Tavuk, Domates)...',
                            hintStyle: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 14,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            provider.updateSearchQuery('');
                          },
                        ),
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InkWell(
                          onTap: () => _openDetailedFilter(provider),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusPill),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: activeFilterCount > 0
                                      ? AppColors.primary
                                      : AppColors.surfaceRecessed,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.tune_rounded,
                                  size: 20,
                                  color: activeFilterCount > 0
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                              if (activeFilterCount > 0)
                                Positioned(
                                  right: -2,
                                  top: -2,
                                  child: Container(
                                    width: 18,
                                    height: 18,
                                    decoration: const BoxDecoration(
                                      color: AppColors.gold,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$activeFilterCount',
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Horizontal Quick Filter Chips
            SliverToBoxAdapter(
              child: SizedBox(
                height: 58,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                  itemCount: _quickChips.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final chip = _quickChips[index];
                    final isSelected =
                        provider.filterCriteria.quickTag == chip.key;
                    return GestureDetector(
                      onTap: () => provider.toggleQuickTag(chip.key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.surface,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusPill),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (chip.emoji != null) ...[
                              Text(
                                chip.emoji!,
                                style: const TextStyle(fontSize: 13),
                              ),
                              const SizedBox(width: 5),
                            ],
                            Text(
                              chip.label,
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Active Detailed Filter Reset Banner
            if (activeFilterCount > 0)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '$activeFilterCount detaylı filtre aktif · ${matches.length} tarif bulundu',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => provider.applyFilterCriteria(
                          provider.filterCriteria.clearDetailed(),
                        ),
                        child: const Text(
                          'Temizle',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.goldDark,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Empty State or Recipe Cards Stream
            if (matches.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          color: AppColors.goldSoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.search_off_rounded,
                          size: 32,
                          color: AppColors.goldDark,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Bu filtrelere uygun tarif bulunamadı',
                        style: Theme.of(context).textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Filtreleri gevşeterek veya kilerine yeni malzeme ekleyerek tarifleri keşfedebilirsin.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: AppColors.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed: () {
                          _searchController.clear();
                          provider.applyFilterCriteria(
                            const RecipeFilterCriteria(),
                          );
                        },
                        child: const Text('Tüm Filtreleri Sıfırla'),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
                sliver: SliverList.separated(
                  itemCount: matches.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final match = matches[index];
                    return _RecipeMatchCard(
                      match: match,
                      isTopHighlighted: index == 0,
                      isFavorite: provider.isFavorite(match.recipe.id),
                      onFavoriteTap: () =>
                          provider.toggleFavorite(match.recipe.id),
                      onOpenDetail: () => _openRecipeDetail(match),
                      onAddMissingTap: () async {
                        await provider.addIngredientsToShoppingList(
                          ingredients: match.missingIngredients,
                          sourceRecipeId: match.recipe.id,
                        );
                        if (!context.mounted) return;
                        final count = match.missingIngredients.length;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '$count eksik malzeme alışveriş listesine eklendi.',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RecipeMatchCard extends StatelessWidget {
  const _RecipeMatchCard({
    required this.match,
    required this.isTopHighlighted,
    required this.isFavorite,
    required this.onFavoriteTap,
    required this.onOpenDetail,
    required this.onAddMissingTap,
  });

  final RecipeMatchResult match;
  final bool isTopHighlighted;
  final bool isFavorite;
  final VoidCallback onFavoriteTap;
  final VoidCallback onOpenDetail;
  final VoidCallback onAddMissingTap;

  @override
  Widget build(BuildContext context) {
    final recipe = match.recipe;
    final highMatch = match.matchPercent >= 80;
    final subBanner = match.primaryBannerSubstitution;

    return GestureDetector(
      onTap: onOpenDetail,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          border: Border.all(color: AppColors.border),
          boxShadow: AppTheme.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Media Header
            SizedBox(
              height: 196,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FoodNetworkImage(imageUrl: recipe.imageUrl),
                  // Subtle top/bottom gradient for legibility
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x45000000),
                          Colors.transparent,
                          Color(0x55000000),
                        ],
                      ),
                    ),
                  ),
                  // Top Controls Row
                  Positioned(
                    left: 12,
                    right: 12,
                    top: 12,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Match Percentage Badge
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: highMatch
                                  ? AppColors.primary
                                  : AppColors.gold,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusPill),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  highMatch
                                      ? Icons.check_circle_rounded
                                      : Icons.tune_rounded,
                                  size: 15,
                                  color: highMatch
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '%${match.matchPercent} Uyumlu (${match.matchedCount}/${match.totalCount} Malzeme)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: highMatch
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Favorite Button
                        GestureDetector(
                          onTap: onFavoriteTap,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 20,
                              color: isFavorite
                                  ? AppColors.gold
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Rating Pill
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xCC1E1B1B),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: AppColors.gold,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${recipe.rating}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '(${recipe.ratingCount})',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Body Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    recipe.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),

                  // Status Banner: Full Match / Smart Substitution / Missing List
                  if (match.isFullMatch)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.successSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 18,
                            color: AppColors.success,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Tüm malzemeler kilerinde hazır! Hemen pişirebilirsin.',
                              style: TextStyle(
                                color: AppColors.success,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (subBanner != null)
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.goldBorder.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.lightbulb_outline_rounded,
                                size: 17,
                                color: AppColors.goldDark,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${match.missingIngredients.length} eksik: ${subBanner.missing.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: onAddMissingTap,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    '+ Al',
                                    style: TextStyle(
                                      color: AppColors.goldDark,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '💡 Kiler İkamesi: ${subBanner.best.rule.title} kullanabilirsin!',
                            style: const TextStyle(
                              color: AppColors.goldDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.errorSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.add_shopping_cart_rounded,
                            size: 17,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${match.missingIngredients.length} eksik: ${match.missingIngredients.map((e) => e.name).join(', ')}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.error,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: onAddMissingTap,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                match.missingIngredients.length == 1
                                    ? '+ Listeye Ekle'
                                    : '+ Tümünü Ekle',
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 12),

                  // Metadata Row
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      _MetaBadge(
                        icon: Icons.schedule_rounded,
                        label: '${recipe.totalMinutes} dk',
                      ),
                      _MetaBadge(
                        icon: Icons.local_fire_department_rounded,
                        iconColor: AppColors.goldDark,
                        label: '${recipe.caloriesPerServing} kcal / por.',
                      ),
                      _MetaBadge(
                        icon: Icons.countertops_outlined,
                        label: recipe.equipmentLabel,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // CTA Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: isTopHighlighted
                        ? ElevatedButton.icon(
                            onPressed: onOpenDetail,
                            icon: const Icon(
                              Icons.soup_kitchen_rounded,
                              size: 18,
                            ),
                            label: const Text('Pişirmeye Başla'),
                          )
                        : ElevatedButton.icon(
                            onPressed: onOpenDetail,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.surfaceRecessed,
                              foregroundColor: AppColors.textPrimary,
                            ),
                            icon: const Icon(
                              Icons.restaurant_rounded,
                              size: 18,
                            ),
                            label: const Text('Detayları İncele'),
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
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({
    required this.icon,
    required this.label,
    this.iconColor = AppColors.textSecondary,
  });

  final IconData icon;
  final String label;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: iconColor),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

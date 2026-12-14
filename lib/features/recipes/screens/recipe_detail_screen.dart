import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/recipe.dart';
import '../../../data/models/substitution_rule.dart';
import '../../../data/providers/sofra_app_provider.dart';
import '../../hands_free/screens/hands_free_kitchen_screen.dart';
import '../logic/recipe_matching_engine.dart';
import '../widgets/portion_scaler_slot.dart';
import '../widgets/recipe_video_header.dart';
import 'smart_substitution_screen.dart';

/// Module 3, 4, 5 & 6 trigger: Recipe Detail screen.
/// Combines embedded YouTube player (`video_id`), macro summary, Person 1's
/// PortionScalerSlot, available/missing ingredient checklist, Smart Substitution
/// launcher, step-by-step guide, Hands-Free Mode entry, and "Bunu Yedim" logger.
class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({
    super.key,
    required this.recipeId,
  });

  final String recipeId;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  int? _currentServings;
  final Set<int> _completedSteps = {};

  Recipe? _findRecipe(SofraAppProvider provider) {
    for (final r in provider.allRecipes) {
      if (r.id == widget.recipeId) return r;
    }
    return null;
  }

  Future<void> _openSubstitution({
    required Recipe recipe,
    required RecipeIngredient missingIngredient,
    required double scaleFactor,
    required List<EvaluatedSubstitution> options,
    String? activeRuleId,
  }) async {
    final chosen = await Navigator.of(context).push<SubstitutionRule>(
      MaterialPageRoute(
        builder: (_) => SmartSubstitutionScreen(
          recipeId: recipe.id,
          missingIngredient: missingIngredient,
          scaleFactor: scaleFactor,
          options: options,
          initialSelectedRuleId: activeRuleId,
        ),
      ),
    );
    if (chosen != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${missingIngredient.name} yerine "${chosen.title}" uygulandı!',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openHandsFree(Recipe recipe, {int initialStepIndex = 0}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HandsFreeKitchenScreen(
          recipe: recipe,
          initialStepIndex: initialStepIndex,
        ),
      ),
    );
  }

  Future<void> _logAsEaten(
    SofraAppProvider provider,
    Recipe recipe,
    int servings,
  ) async {
    // Default logs 1 serving (or lets user pick how many portions they ate)
    final portionChoice = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        var eatenPortions = 1;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final kcal = recipe.caloriesPerServing * eatenPortions;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Günlük Kalori Kaydı ("Bunu Yedim")',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    recipe.title,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Kaç porsiyon yedin?',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: eatenPortions > 1
                                  ? () => setSheetState(() => eatenPortions--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text(
                              '$eatenPortions',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            IconButton(
                              onPressed: eatenPortions < 6
                                  ? () => setSheetState(() => eatenPortions++)
                                  : null,
                              icon: const Icon(
                                Icons.add_circle,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _MiniMacroLabel(label: 'Kalori', value: '$kcal kcal'),
                      _MiniMacroLabel(
                        label: 'Protein',
                        value: '${recipe.proteinG * eatenPortions}g',
                      ),
                      _MiniMacroLabel(
                        label: 'Karb',
                        value: '${recipe.carbG * eatenPortions}g',
                      ),
                      _MiniMacroLabel(
                        label: 'Yağ',
                        value: '${recipe.fatG * eatenPortions}g',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(eatenPortions),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_rounded, size: 20),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Günlüğe Kaydet (+$kcal kcal)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (portionChoice == null) return;
    await provider.logMealFromRecipe(
      recipe: recipe,
      servings: portionChoice,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${recipe.title} (+${recipe.caloriesPerServing * portionChoice} kcal) günlüğe eklendi!',
        ),
        action: SnackBarAction(
          label: 'Kaloriye Git',
          textColor: AppColors.gold,
          onPressed: () {
            provider.setTabIndex(2);
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SofraAppProvider>();
    final recipe = _findRecipe(provider);

    if (recipe == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tarif Detayı')),
        body: const Center(child: Text('Tarif bulunamadı.')),
      );
    }

    final servings = _currentServings ?? recipe.baseServings;
    final scaleFactor = servings / recipe.baseServings;
    final match = provider.evaluateRecipe(recipe);
    final pantryMap = provider.pantryByKey;
    final primarySub = match.primaryBannerSubstitution;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Tarif Detayı',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: match.matchPercent >= 80
                  ? AppColors.primary
                  : AppColors.gold,
              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            ),
            child: Text(
              '%${match.matchPercent} Uyumlu',
              style: TextStyle(
                color: match.matchPercent >= 80
                    ? Colors.white
                    : AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
              children: [
                // 1. Embedded YouTube Video Header (uses recipe.videoId)
                RecipeVideoHeader(
                  videoId: recipe.videoId,
                  imageUrl: recipe.imageUrl,
                  durationLabel: recipe.videoDuration,
                  isFavorite: provider.isFavorite(recipe.id),
                  onFavoriteTap: () => provider.toggleFavorite(recipe.id),
                ),

                const SizedBox(height: 16),

                // 2. Title & Quick Info Pills
                Text(
                  recipe.title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoChip(
                      icon: Icons.schedule_rounded,
                      label: 'Hazırlık: ${recipe.totalMinutes} dk',
                    ),
                    _InfoChip(
                      icon: Icons.star_rounded,
                      iconColor: AppColors.gold,
                      label: '${recipe.rating} (${recipe.ratingCount})',
                    ),
                    _InfoChip(
                      icon: Icons.countertops_outlined,
                      label: recipe.equipmentLabel,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // 3. Per-Serving Macros Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'PORSİYON BAŞINA MAKROLAR',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textMuted,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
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
                            child: const Text(
                              'Dengeli Tabak',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.goldDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _MacroBox(
                            value: '${recipe.caloriesPerServing}',
                            label: 'KCAL',
                            highlighted: true,
                          ),
                          const SizedBox(width: 8),
                          _MacroBox(
                            value: '${recipe.proteinG}g',
                            label: 'PROTEİN',
                          ),
                          const SizedBox(width: 8),
                          _MacroBox(
                            value: '${recipe.carbG}g',
                            label: 'KARB',
                          ),
                          const SizedBox(width: 8),
                          _MacroBox(
                            value: '${recipe.fatG}g',
                            label: 'YAĞ',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 4. Smart Portion Scaler Slot (Person 1 integration point)
                PortionScalerSlot(
                  baseServings: recipe.baseServings,
                  currentServings: servings,
                  onChanged: (next) => setState(() => _currentServings = next),
                ),

                const SizedBox(height: 20),

                // 5. Ingredients Section Header
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusPill),
                          ),
                          child: const Text(
                            'Malzemeler',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.goldSoft,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusPill),
                          ),
                          child: const Text(
                            'Kiler Eşleşmesi',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.goldDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${match.matchedCount} Hazır, ',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.success,
                          ),
                        ),
                        Text(
                          '${match.missingIngredients.length} Eksik',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Ingredient Status Cards (Green Check vs Red Cross vs Gold Substituted)
                ...recipe.ingredients.map((ing) {
                  final pantryItem = pantryMap[ing.ingredientKey];
                  final isAvailable =
                      pantryItem != null && pantryItem.isAvailable;
                  final appliedSub =
                      match.substitutedIngredients[ing.ingredientKey];
                  final subOptions = match.smartSuggestions[ing.ingredientKey];

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _IngredientStatusTile(
                      ingredient: ing,
                      scaledAmount: ing.formattedAmount(scaleFactor),
                      isAvailable: isAvailable,
                      storageLocation: pantryItem?.storageLocation,
                      appliedSubstitution: appliedSub,
                      hasSubstitutionOptions:
                          subOptions != null && subOptions.isNotEmpty,
                      onOpenSubstitution:
                          (subOptions != null && subOptions.isNotEmpty)
                              ? () => _openSubstitution(
                                    recipe: recipe,
                                    missingIngredient: ing,
                                    scaleFactor: scaleFactor,
                                    options: subOptions,
                                  )
                              : null,
                      onUndoSubstitution: appliedSub != null
                          ? () => provider.removeSubstitution(
                                recipeId: recipe.id,
                                missingIngredientKey: ing.ingredientKey,
                              )
                          : null,
                    ),
                  );
                }),

                // 6. Highlighted Smart Substitution Suggestion Card
                if (primarySub != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppColors.goldSoft.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                      border: Border.all(color: AppColors.gold, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: const BoxDecoration(
                                color: AppColors.gold,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.lightbulb_outline_rounded,
                                size: 18,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Akıllı İkame Önerisi',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gold,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusPill,
                                ),
                              ),
                              child: Text(
                                '%${primarySub.best.rule.compatibilityPercent} Uyumlu',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${primarySub.missing.name} yerine dolabındaki malzemeleri kullanabilirsin: ${primarySub.best.rule.ratioInstruction}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.gold,
                              foregroundColor: AppColors.textPrimary,
                            ),
                            onPressed: () => _openSubstitution(
                              recipe: recipe,
                              missingIngredient: primarySub.missing,
                              scaleFactor: scaleFactor,
                              options: match.smartSuggestions[
                                      primarySub.missing.ingredientKey] ??
                                  [primarySub.best],
                            ),
                            icon: const Icon(Icons.swap_horiz_rounded),
                            label: const Text('Bu İkameyi Seç & Uygula'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // 7. Add Missing Ingredients to Shopping List Button
                if (match.missingIngredients.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      await provider.addIngredientsToShoppingList(
                        ingredients: match.missingIngredients,
                        sourceRecipeId: recipe.id,
                        scaleFactor: scaleFactor,
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${match.missingIngredients.length} eksik malzeme alışveriş listesine eklendi.',
                          ),
                          action: SnackBarAction(
                            label: 'Listeye Git',
                            textColor: AppColors.gold,
                            onPressed: () {
                              provider.setTabIndex(3);
                              Navigator.of(context)
                                  .popUntil((route) => route.isFirst);
                            },
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusCard),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.shopping_basket_outlined,
                            color: AppColors.goldDark,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Eksikleri Alışveriş Listesine Ekle (${match.missingIngredients.length} Malzeme: ${match.missingIngredients.map((e) => e.name).join(', ')})',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // 8. Preparation Steps Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusPill),
                      ),
                      child: Text(
                        'Hazırlanışı (${recipe.steps.length} Adım)',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Pişirme Süresi: ${recipe.cookMinutes} dk',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // 9. Hands-Free Kitchen Mode Launcher Card
                InkWell(
                  onTap: () => _openHandsFree(recipe),
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.mic_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Eller Serbest Mutfak Modu',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Sesli yönlendirme & büyük yazılar',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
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
                              Icon(
                                Icons.visibility_outlined,
                                size: 14,
                                color: AppColors.goldDark,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Ekran\nKapanmaz',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.goldDark,
                                  height: 1.15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // 10. Step-by-step Instructions Cards
                ...List.generate(recipe.steps.length, (index) {
                  final step = recipe.steps[index];
                  final done = _completedSteps.contains(step.stepNumber);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: done ? 0.6 : 1.0,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusCard),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: const BoxDecoration(
                                    color: AppColors.gold,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '${step.stepNumber}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    step.title,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      decoration: done
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => setState(() {
                                    if (done) {
                                      _completedSteps.remove(step.stepNumber);
                                    } else {
                                      _completedSteps.add(step.stepNumber);
                                    }
                                  }),
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: done
                                          ? AppColors.success
                                          : AppColors.surfaceRecessed,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.check_rounded,
                                      size: 18,
                                      color: done
                                          ? Colors.white
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              step.instruction,
                              style: TextStyle(
                                fontSize: 14.5,
                                height: 1.55,
                                color: AppColors.textPrimary,
                                decoration:
                                    done ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            if (step.timerSeconds != null) ...[
                              const SizedBox(height: 12),
                              InkWell(
                                onTap: () => _openHandsFree(
                                  recipe,
                                  initialStepIndex: index,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusPill,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusPill,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.timer_outlined,
                                        size: 15,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${(step.timerSeconds! / 60).ceil()} Dk Sayaç Başlat',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),

          // Sticky Bottom "Bunu Yedim (Günlüğe Ekle)" CTA
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: () => _logAsEaten(provider, recipe, servings),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.restaurant_rounded, size: 20),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: Text(
                          'Bunu Yedim (Günlüğe Ekle)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusPill),
                        ),
                        child: Text(
                          '+${recipe.caloriesPerServing} kcal',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    this.iconColor = AppColors.goldDark,
  });

  final IconData icon;
  final String label;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: iconColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroBox extends StatelessWidget {
  const _MacroBox({
    required this.value,
    required this.label,
    this.highlighted = false,
  });

  final String value;
  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: highlighted ? AppColors.goldSoft : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: highlighted ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniMacroLabel extends StatelessWidget {
  const _MiniMacroLabel({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _IngredientStatusTile extends StatelessWidget {
  const _IngredientStatusTile({
    required this.ingredient,
    required this.scaledAmount,
    required this.isAvailable,
    this.storageLocation,
    this.appliedSubstitution,
    required this.hasSubstitutionOptions,
    this.onOpenSubstitution,
    this.onUndoSubstitution,
  });

  final RecipeIngredient ingredient;
  final String scaledAmount;
  final bool isAvailable;
  final String? storageLocation;
  final SubstitutionRule? appliedSubstitution;
  final bool hasSubstitutionOptions;
  final VoidCallback? onOpenSubstitution;
  final VoidCallback? onUndoSubstitution;

  @override
  Widget build(BuildContext context) {
    final isSubstituted = appliedSubstitution != null;
    final isMissing = !isAvailable && !isSubstituted;

    final bgColor = isMissing
        ? AppColors.errorSoft
        : isSubstituted
            ? AppColors.goldSoft
            : AppColors.surface;
    final borderColor = isMissing
        ? AppColors.errorBorder
        : isSubstituted
            ? AppColors.goldBorder
            : AppColors.border;

    return InkWell(
      onTap: isMissing ? onOpenSubstitution : null,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            // Status Icon: Green Check (In Stock), Gold Swap (Substituted), Red X (Missing)
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isMissing
                    ? AppColors.error
                    : isSubstituted
                        ? AppColors.gold
                        : AppColors.successSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isMissing
                    ? Icons.close_rounded
                    : isSubstituted
                        ? Icons.swap_horiz_rounded
                        : Icons.check_rounded,
                size: 16,
                color: isMissing
                    ? Colors.white
                    : isSubstituted
                        ? AppColors.textPrimary
                        : AppColors.success,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$scaledAmount ${ingredient.name}',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      decoration:
                          isSubstituted ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (isAvailable)
                    Text(
                      'Kilerinde var · ${storageLocation ?? "Kiler"}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.success,
                      ),
                    )
                  else if (isSubstituted)
                    Text(
                      'İkame: ${appliedSubstitution!.title}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldDark,
                      ),
                    )
                  else
                    Text(
                      hasSubstitutionOptions
                          ? 'Kilerinde Yok (Eksik) · İkame önerisi için dokun'
                          : 'Kilerinde Yok (Eksik)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.error,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isSubstituted && onUndoSubstitution != null)
              TextButton(
                onPressed: onUndoSubstitution,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                ),
                child: const Text(
                  'Geri Al',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              )
            else if (ingredient.prepNote.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 112),
                child: Text(
                  ingredient.prepNote,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else if (ingredient.roleTag.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                ),
                child: Text(
                  ingredient.roleTag,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

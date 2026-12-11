import '../../../data/models/pantry_item.dart';
import '../../../data/models/recipe.dart';
import '../../../data/models/substitution_rule.dart';

/// Filter criteria used by both the Home quick chips and the Detailed Filter screen.
class RecipeFilterCriteria {
  const RecipeFilterCriteria({
    this.searchQuery = '',
    this.quickTag,
    this.mealTypes = const {},
    this.maxMinutes,
    this.difficulty,
    this.equipment = const {},
    this.dietTags = const {},
    this.onlyFullPantryMatch = false,
  });

  final String searchQuery;
  final String? quickTag;
  final Set<String> mealTypes;
  final int? maxMinutes; // 15, 30, 45 or null (all)
  final String? difficulty; // 'easy', 'medium', 'hard' or null
  final Set<String> equipment;
  final Set<String> dietTags;
  final bool onlyFullPantryMatch;

  int get activeDetailedGroupCount {
    var count = 0;
    if (mealTypes.isNotEmpty) count++;
    if (maxMinutes != null) count++;
    if (difficulty != null) count++;
    if (equipment.isNotEmpty) count++;
    if (dietTags.isNotEmpty) count++;
    if (onlyFullPantryMatch) count++;
    return count;
  }

  RecipeFilterCriteria copyWith({
    String? searchQuery,
    String? quickTag,
    bool clearQuickTag = false,
    Set<String>? mealTypes,
    int? maxMinutes,
    bool clearMaxMinutes = false,
    String? difficulty,
    bool clearDifficulty = false,
    Set<String>? equipment,
    Set<String>? dietTags,
    bool? onlyFullPantryMatch,
  }) {
    return RecipeFilterCriteria(
      searchQuery: searchQuery ?? this.searchQuery,
      quickTag: clearQuickTag ? null : (quickTag ?? this.quickTag),
      mealTypes: mealTypes ?? this.mealTypes,
      maxMinutes: clearMaxMinutes ? null : (maxMinutes ?? this.maxMinutes),
      difficulty: clearDifficulty ? null : (difficulty ?? this.difficulty),
      equipment: equipment ?? this.equipment,
      dietTags: dietTags ?? this.dietTags,
      onlyFullPantryMatch: onlyFullPantryMatch ?? this.onlyFullPantryMatch,
    );
  }

  RecipeFilterCriteria clearDetailed() {
    return RecipeFilterCriteria(
      searchQuery: searchQuery,
      quickTag: quickTag,
    );
  }
}

/// Evaluation of a single substitution suggestion against the user's current pantry.
class EvaluatedSubstitution {
  const EvaluatedSubstitution({
    required this.rule,
    required this.missingSubKeys,
  });

  final SubstitutionRule rule;
  final List<String> missingSubKeys;

  bool get isFullyInPantry => missingSubKeys.isEmpty;
}

/// Result of matching a [Recipe] against the user's available pantry items.
class RecipeMatchResult {
  const RecipeMatchResult({
    required this.recipe,
    required this.availableIngredients,
    required this.missingIngredients,
    required this.substitutedIngredients,
    required this.matchPercent,
    required this.smartSuggestions,
  });

  final Recipe recipe;
  final List<RecipeIngredient> availableIngredients;
  final List<RecipeIngredient> missingIngredients;

  /// Map of `missingIngredientKey -> applied SubstitutionRule`.
  final Map<String, SubstitutionRule> substitutedIngredients;

  /// `(eşleşen / gerekli) * 100` rounded to nearest integer.
  final int matchPercent;

  /// Available substitution rules keyed by `missingIngredientKey`.
  final Map<String, List<EvaluatedSubstitution>> smartSuggestions;

  int get matchedCount =>
      availableIngredients.length + substitutedIngredients.length;
  int get totalCount => recipe.ingredients.length;
  bool get isFullMatch => missingIngredients.isEmpty;

  /// Returns the highest-confidence in-pantry substitution for quick card banners.
  ({RecipeIngredient missing, EvaluatedSubstitution best})?
      get primaryBannerSubstitution {
    for (final missing in missingIngredients) {
      final options = smartSuggestions[missing.ingredientKey];
      if (options != null && options.isNotEmpty && options.first.isFullyInPantry) {
        return (missing: missing, best: options.first);
      }
    }
    return null;
  }
}

/// Pure domain engine implementing:
/// - `(eşleşen / gerekli) * 100` recipe matching
/// - Smart substitution ranking against pantry items
/// - Quick & detailed filtering + user allergen exclusion
abstract final class RecipeMatchingEngine {
  static RecipeMatchResult evaluateRecipe({
    required Recipe recipe,
    required Set<String> availablePantryKeys,
    required List<SubstitutionRule> allRules,
    Map<String, SubstitutionRule> appliedSubstitutions = const {},
  }) {
    final available = <RecipeIngredient>[];
    final missing = <RecipeIngredient>[];
    final substituted = <String, SubstitutionRule>{};
    final suggestions = <String, List<EvaluatedSubstitution>>{};

    for (final ing in recipe.ingredients) {
      if (availablePantryKeys.contains(ing.ingredientKey)) {
        available.add(ing);
      } else if (appliedSubstitutions.containsKey(ing.ingredientKey)) {
        substituted[ing.ingredientKey] = appliedSubstitutions[ing.ingredientKey]!;
      } else {
        missing.add(ing);
        final evaluated = evaluateSubstitutionsForIngredient(
          ingredientKey: ing.ingredientKey,
          availablePantryKeys: availablePantryKeys,
          allRules: allRules,
        );
        if (evaluated.isNotEmpty) {
          suggestions[ing.ingredientKey] = evaluated;
        }
      }
    }

    final total = recipe.ingredients.length;
    final matched = available.length + substituted.length;
    final percent = total == 0 ? 100 : ((matched / total) * 100).round();

    return RecipeMatchResult(
      recipe: recipe,
      availableIngredients: available,
      missingIngredients: missing,
      substitutedIngredients: substituted,
      matchPercent: percent.clamp(0, 100),
      smartSuggestions: suggestions,
    );
  }

  static List<EvaluatedSubstitution> evaluateSubstitutionsForIngredient({
    required String ingredientKey,
    required Set<String> availablePantryKeys,
    required List<SubstitutionRule> allRules,
  }) {
    final matchingRules = allRules
        .where((r) => r.missingIngredientKey == ingredientKey)
        .map((rule) {
      final missingSubs = rule.substituteIngredientKeys
          .where((k) => !availablePantryKeys.contains(k))
          .toList();
      return EvaluatedSubstitution(rule: rule, missingSubKeys: missingSubs);
    }).toList();

    matchingRules.sort((a, b) {
      // Prioritize fully in-pantry substitutions, then higher compatibility %
      if (a.isFullyInPantry != b.isFullyInPantry) {
        return a.isFullyInPantry ? -1 : 1;
      }
      if (a.missingSubKeys.length != b.missingSubKeys.length) {
        return a.missingSubKeys.length.compareTo(b.missingSubKeys.length);
      }
      return b.rule.compatibilityPercent.compareTo(a.rule.compatibilityPercent);
    });
    return matchingRules;
  }

  static List<RecipeMatchResult> rankAndFilter({
    required List<Recipe> recipes,
    required List<PantryItem> pantryItems,
    required List<SubstitutionRule> substitutionRules,
    required RecipeFilterCriteria criteria,
    List<String> userAllergens = const [],
    Map<String, Map<String, SubstitutionRule>> appliedByRecipe = const {},
  }) {
    final availableKeys = pantryItems
        .where((item) => item.isAvailable)
        .map((item) => item.ingredientKey)
        .toSet();

    final normalizedQuery = criteria.searchQuery.trim().toLowerCase();
    final allergenSet = userAllergens.map((a) => a.toLowerCase()).toSet();

    final results = <RecipeMatchResult>[];

    for (final recipe in recipes) {
      // 1. Respect user profile allergen exclusions (Person 1 integration)
      if (allergenSet.isNotEmpty &&
          recipe.allergens.any((a) => allergenSet.contains(a.toLowerCase()))) {
        continue;
      }

      // 2. Text search across title, subtitle, and ingredient names
      if (normalizedQuery.isNotEmpty) {
        final matchesText = recipe.title.toLowerCase().contains(normalizedQuery) ||
            recipe.subtitle.toLowerCase().contains(normalizedQuery) ||
            recipe.ingredients.any(
              (ing) => ing.name.toLowerCase().contains(normalizedQuery),
            );
        if (!matchesText) continue;
      }

      // 3. Home quick chip filter
      if (criteria.quickTag != null && criteria.quickTag!.isNotEmpty) {
        final tag = criteria.quickTag!;
        final matchesQuick = switch (tag) {
          '15_dk_alti' => recipe.totalMinutes <= 15,
          _ => recipe.quickTags.contains(tag) ||
              recipe.dietTags.contains(tag) ||
              recipe.equipment.contains(tag),
        };
        if (!matchesQuick) continue;
      }

      // 4. Detailed filters
      if (criteria.mealTypes.isNotEmpty &&
          !recipe.mealTypes.any(criteria.mealTypes.contains)) {
        continue;
      }
      if (criteria.maxMinutes != null &&
          recipe.totalMinutes > criteria.maxMinutes!) {
        continue;
      }
      if (criteria.difficulty != null &&
          recipe.difficulty != criteria.difficulty) {
        continue;
      }
      if (criteria.equipment.isNotEmpty &&
          !criteria.equipment.every(recipe.equipment.contains)) {
        continue;
      }
      if (criteria.dietTags.isNotEmpty &&
          !criteria.dietTags.every(recipe.dietTags.contains)) {
        continue;
      }

      final match = evaluateRecipe(
        recipe: recipe,
        availablePantryKeys: availableKeys,
        allRules: substitutionRules,
        appliedSubstitutions: appliedByRecipe[recipe.id] ?? const {},
      );

      if (criteria.onlyFullPantryMatch && !match.isFullMatch) {
        continue;
      }

      results.add(match);
    }

    // Sort highest match percentage first, then fewest missing, then rating
    results.sort((a, b) {
      final byPercent = b.matchPercent.compareTo(a.matchPercent);
      if (byPercent != 0) return byPercent;
      final byMissing =
          a.missingIngredients.length.compareTo(b.missingIngredients.length);
      if (byMissing != 0) return byMissing;
      return b.recipe.rating.compareTo(a.recipe.rating);
    });

    return results;
  }
}

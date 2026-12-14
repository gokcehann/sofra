import 'package:flutter_test/flutter_test.dart';
import 'package:sofra_mobil/data/seed/seed_data.dart';
import 'package:sofra_mobil/features/hands_free/logic/voice_command_parser.dart';
import 'package:sofra_mobil/features/recipes/logic/recipe_matching_engine.dart';

void main() {
  group('RecipeMatchingEngine', () {
    final pantry = SeedData.defaultPantryItems('u1');
    final availableKeys =
        pantry.where((i) => i.isAvailable).map((i) => i.ingredientKey).toSet();

    test('computes (matched / required) * 100 accurately and sorts descending',
        () {
      final results = RecipeMatchingEngine.rankAndFilter(
        recipes: SeedData.recipes,
        pantryItems: pantry,
        substitutionRules: SeedData.substitutionRules,
        criteria: const RecipeFilterCriteria(),
      );

      expect(results, isNotEmpty);
      for (var i = 0; i < results.length - 1; i++) {
        expect(
          results[i].matchPercent,
          greaterThanOrEqualTo(results[i + 1].matchPercent),
        );
      }

      // Menemen has all 6 ingredients in default pantry => 100%
      final menemen =
          results.firstWhere((r) => r.recipe.id == 'tek_tavada_menemen');
      expect(menemen.matchPercent, 100);
      expect(menemen.missingIngredients, isEmpty);

      // Kremalı Mantarlı Penne misses only sivi_krema (6/7 => 86%)
      final penne =
          results.firstWhere((r) => r.recipe.id == 'kremali_mantarli_penne');
      expect(penne.matchedCount, 6);
      expect(penne.totalCount, 7);
      expect(penne.matchPercent, ((6 / 7) * 100).round());
      expect(penne.missingIngredients.single.ingredientKey, 'sivi_krema');
    });

    test('recommends in-pantry substitution and updates recipe match to 100%',
        () {
      final penneRecipe = SeedData.recipes
          .firstWhere((r) => r.id == 'kremali_mantarli_penne');

      final before = RecipeMatchingEngine.evaluateRecipe(
        recipe: penneRecipe,
        availablePantryKeys: availableKeys,
        allRules: SeedData.substitutionRules,
      );
      final bestBanner = before.primaryBannerSubstitution;
      expect(bestBanner, isNotNull);
      expect(bestBanner!.best.rule.id, 'sub_krema_1'); // Süt + Tereyağı
      expect(bestBanner.best.isFullyInPantry, isTrue);

      final after = RecipeMatchingEngine.evaluateRecipe(
        recipe: penneRecipe,
        availablePantryKeys: availableKeys,
        allRules: SeedData.substitutionRules,
        appliedSubstitutions: {'sivi_krema': bestBanner.best.rule},
      );
      expect(after.matchPercent, 100);
      expect(after.isFullMatch, isTrue);
    });

    test('applies quick filters, detailed filters, and user allergen exclusion',
        () {
      final quick15 = RecipeMatchingEngine.rankAndFilter(
        recipes: SeedData.recipes,
        pantryItems: pantry,
        substitutionRules: SeedData.substitutionRules,
        criteria: const RecipeFilterCriteria(quickTag: '15_dk_alti'),
      );
      expect(quick15, isNotEmpty);
      expect(quick15.every((r) => r.recipe.totalMinutes <= 15), isTrue);

      final lactoseFree = RecipeMatchingEngine.rankAndFilter(
        recipes: SeedData.recipes,
        pantryItems: pantry,
        substitutionRules: SeedData.substitutionRules,
        criteria: const RecipeFilterCriteria(),
        userAllergens: const ['laktoz'],
      );
      expect(
        lactoseFree.every((r) => !r.recipe.allergens.contains('laktoz')),
        isTrue,
      );

      final fullOnly = RecipeMatchingEngine.rankAndFilter(
        recipes: SeedData.recipes,
        pantryItems: pantry,
        substitutionRules: SeedData.substitutionRules,
        criteria: const RecipeFilterCriteria(onlyFullPantryMatch: true),
      );
      expect(fullOnly, isNotEmpty);
      expect(fullOnly.every((r) => r.isFullMatch), isTrue);
    });

    test('has 20-30 fixed substitution rules in seed data', () {
      expect(SeedData.substitutionRules.length, greaterThanOrEqualTo(20));
      expect(SeedData.substitutionRules.length, lessThanOrEqualTo(30));
    });

    test('has 50 unique verified recipes whose ingredients all exist in pantry',
        () {
      expect(SeedData.recipes.length, 50);
      final ids = SeedData.recipes.map((r) => r.id).toSet();
      final videoIds = SeedData.recipes.map((r) => r.videoId).toSet();
      expect(ids.length, 50);
      expect(videoIds.length, 50);
      expect(videoIds.every((v) => v.length == 11), isTrue);

      final allPantryKeys = pantry.map((p) => p.ingredientKey).toSet();
      for (final recipe in SeedData.recipes) {
        for (final ing in recipe.ingredients) {
          expect(
            allPantryKeys.contains(ing.ingredientKey),
            isTrue,
            reason:
                'Missing pantry key "${ing.ingredientKey}" for recipe "${recipe.id}"',
          );
        }
      }
    });
  });

  group('VoiceCommandParser', () {
    test('recognizes core Turkish hands-free commands', () {
      expect(
        VoiceCommandParser.parse('sonraki adım'),
        KitchenVoiceCommand.nextStep,
      );
      expect(
        VoiceCommandParser.parse('İleri'),
        KitchenVoiceCommand.nextStep,
      );
      expect(
        VoiceCommandParser.parse('Önceki'),
        KitchenVoiceCommand.previousStep,
      );
      expect(
        VoiceCommandParser.parse('tekrar oku lütfen'),
        KitchenVoiceCommand.repeatStep,
      );
      expect(
        VoiceCommandParser.parse('sayaç başlat'),
        KitchenVoiceCommand.startTimer,
      );
      expect(
        VoiceCommandParser.parse('sayacı durdur'),
        KitchenVoiceCommand.pauseTimer,
      );
      expect(VoiceCommandParser.parse('merhaba dünya'), isNull);
    });
  });
}

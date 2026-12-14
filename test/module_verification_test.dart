import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sofra_mobil/data/models/daily_log.dart';
import 'package:sofra_mobil/data/models/pantry_item.dart';
import 'package:sofra_mobil/data/models/recipe.dart';
import 'package:sofra_mobil/data/models/shopping_item.dart';
import 'package:sofra_mobil/data/models/substitution_rule.dart';
import 'package:sofra_mobil/data/models/user_profile.dart';
import 'package:sofra_mobil/data/providers/sofra_app_provider.dart';
import 'package:sofra_mobil/data/seed/seed_data.dart';
import 'package:sofra_mobil/data/services/firestore_service.dart';
import 'package:sofra_mobil/features/hands_free/screens/hands_free_kitchen_screen.dart';
import 'package:sofra_mobil/features/nutrition/screens/calorie_nutrition_screen.dart';
import 'package:sofra_mobil/features/recipes/logic/recipe_matching_engine.dart';
import 'package:sofra_mobil/features/recipes/screens/detailed_filter_screen.dart';
import 'package:sofra_mobil/features/recipes/screens/home_recipes_screen.dart';
import 'package:sofra_mobil/features/recipes/screens/recipe_detail_screen.dart';
import 'package:sofra_mobil/features/recipes/screens/smart_substitution_screen.dart';

class _FakeFirestoreService implements FirestoreService {
  @override
  User? get currentUser => null;

  @override
  bool get isSignedIn => false;

  @override
  String get currentUserId => SeedData.defaultUserId;

  @override
  Stream<User?> authStateChanges() => const Stream.empty();

  @override
  Future<void> signOut() async {}

  @override
  Future<bool> seedIfEmpty(String userId) async => false;

  @override
  Stream<List<Recipe>> streamRecipes() => const Stream.empty();

  @override
  Stream<List<SubstitutionRule>> streamSubstitutions() => const Stream.empty();

  @override
  Stream<List<PantryItem>> streamPantry(String userId) => const Stream.empty();

  @override
  Stream<UserProfile?> streamUserProfile(String userId) => const Stream.empty();

  @override
  Stream<List<DailyLog>> streamDailyLogs(String userId) => const Stream.empty();

  @override
  Stream<List<ShoppingItem>> streamShoppingList(String userId) =>
      const Stream.empty();

  @override
  Future<void> toggleFavoriteRecipe({
    required String userId,
    required String recipeId,
    required bool isCurrentlyFavorite,
  }) async {}

  @override
  Future<void> addShoppingItems({
    required String userId,
    required List<RecipeIngredient> ingredients,
    required String sourceRecipeId,
    double scaleFactor = 1.0,
  }) async {}

  @override
  Future<void> upsertShoppingItem(ShoppingItem item) async {}

  @override
  Future<void> setShoppingItemsChecked(List<ShoppingItem> items) async {}

  @override
  Future<void> deleteShoppingItem(String itemId) async {}

  @override
  Future<void> deleteShoppingItems(List<String> itemIds) async {}

  @override
  Future<void> addDailyLog(DailyLog log) async {}

  @override
  Future<void> deleteDailyLog(String logId) async {}

  @override
  Future<void> updateUserCalorieGoal({
    required String userId,
    required int dailyCalorieGoal,
  }) async {}

  @override
  Future<void> togglePantryItemAvailability({
    required String itemId,
    required bool isAvailable,
  }) async {}

  @override
  Future<void> upsertPantryItem(PantryItem item) async {}

  @override
  Future<void> deletePantryItem(String itemId) async {}

  @override
  Future<void> setMultiplePantryAvailability({
    required List<String> itemIds,
    required bool isAvailable,
  }) async {}

  @override
  Future<void> upsertMultiplePantryItems(List<PantryItem> items) async {}

  @override
  Future<void> saveUserProfile(UserProfile profile) async {}

  @override
  Future<void> updateUserAllergens({
    required String userId,
    required List<String> allergens,
  }) async {}

  @override
  Future<void> updateUserDisplayName({
    required String userId,
    required String displayName,
  }) async {}

  @override
  Future<void> updateUserNutritionGoals({
    required String userId,
    required int dailyCalorieGoal,
    required int proteinGoalG,
    required int carbGoalG,
    required int fatGoalG,
  }) async {}
}

Widget _wrapWithProvider(SofraAppProvider provider, Widget home) {
  return ChangeNotifierProvider<SofraAppProvider>.value(
    value: provider,
    child: MaterialApp(home: home),
  );
}

void main() {
  // Compact 360x780 phone screen to catch any RenderFlex overflow issues
  const compactPhoneSize = Size(360, 780);

  void configureCompactViewport(WidgetTester tester) {
    tester.view.physicalSize = compactPhoneSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets('Module 1 & 2: HomeRecipesScreen renders without overflow on 360px',
      (tester) async {
    configureCompactViewport(tester);
    final provider = SofraAppProvider(firestoreService: _FakeFirestoreService());
    addTearDown(provider.dispose);

    await tester.pumpWidget(_wrapWithProvider(provider, const HomeRecipesScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Kiler & Sofra'), findsOneWidget);
    expect(find.text('Dolabındakilerle ne pişirelim?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Module 2: DetailedFilterScreen renders and filters without overflow on 360px',
      (tester) async {
    configureCompactViewport(tester);
    final provider = SofraAppProvider(firestoreService: _FakeFirestoreService());
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      _wrapWithProvider(
        provider,
        const DetailedFilterScreen(initialCriteria: RecipeFilterCriteria()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Filtrele & Kısıtla'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Module 3 & 5: RecipeDetailScreen & "Bunu Yedim" button render without overflow on 360px',
      (tester) async {
    configureCompactViewport(tester);
    final provider = SofraAppProvider(firestoreService: _FakeFirestoreService());
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      _wrapWithProvider(
        provider,
        const RecipeDetailScreen(recipeId: 'kremali_mantarli_penne'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Tarif Detayı'), findsOneWidget);
    expect(find.text('Bunu Yedim (Günlüğe Ekle)'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Tap "Bunu Yedim" and log a meal into DailyLog
    final logsBefore = provider.dailyLogs.length;
    await tester.tap(find.text('Bunu Yedim (Günlüğe Ekle)'));
    await tester.pumpAndSettle();
    expect(find.text('Kaç porsiyon yedin?'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.check_rounded).last);
    await tester.pumpAndSettle();
    expect(provider.dailyLogs.length, logsBefore + 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Module 4: SmartSubstitutionScreen applies substitution without overflow on 360px',
      (tester) async {
    configureCompactViewport(tester);
    final provider = SofraAppProvider(firestoreService: _FakeFirestoreService());
    addTearDown(provider.dispose);

    final penne = provider.allRecipes
        .firstWhere((r) => r.id == 'kremali_mantarli_penne');
    final matchBefore = provider.evaluateRecipe(penne);
    final missingCream = matchBefore.missingIngredients.single;
    final options = matchBefore.smartSuggestions[missingCream.ingredientKey]!;

    await tester.pumpWidget(
      _wrapWithProvider(
        provider,
        SmartSubstitutionScreen(
          recipeId: penne.id,
          missingIngredient: missingCream,
          scaleFactor: 1.0,
          options: options,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Akıllı İkame / Yerine Şunu Koy'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Bu İkameyi Seç ve Tarifi Güncelle'));
    await tester.pumpAndSettle();

    final matchAfter = provider.evaluateRecipe(penne);
    expect(matchAfter.matchPercent, 100);
    expect(matchAfter.isFullMatch, isTrue);
  });

  testWidgets(
      'Module 6: CalorieNutritionScreen renders summary, chart & logs without overflow on 360px',
      (tester) async {
    configureCompactViewport(tester);
    final provider = SofraAppProvider(firestoreService: _FakeFirestoreService());
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      _wrapWithProvider(provider, const CalorieNutritionScreen()),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Kalori & Beslenme'), findsOneWidget);
    expect(find.text('Günlük Kalori Özeti'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Scroll to manual meal CTA, open sheet, submit, and verify zero dispose error
    await tester.scrollUntilVisible(
      find.text('+ Manuel Kalori / Öğün Ekle'),
      300,
    );
    await tester.tap(find.text('+ Manuel Kalori / Öğün Ekle'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Öğün Adı'),
      'Izgara Tavuk Salata',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Kalori (kcal)'),
      '380',
    );
    final countBefore = provider.dailyLogs.length;
    await tester.tap(find.text('Günlüğe Kaydet'));
    await tester.pumpAndSettle();

    expect(provider.dailyLogs.length, countBefore + 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Module 7: HandsFreeKitchenScreen steps & timer work without overflow on 360px',
      (tester) async {
    configureCompactViewport(tester);
    final recipe = SeedData.recipes.first;

    await tester.pumpWidget(
      MaterialApp(home: HandsFreeKitchenScreen(recipe: recipe)),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Pişirme Modu'), findsOneWidget);
    expect(find.text('Adım 1 / ${recipe.steps.length}'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Advance to step 2 via bottom CTA
    await tester.tap(find.text('Sonraki Adım'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Adım 2 / ${recipe.steps.length}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

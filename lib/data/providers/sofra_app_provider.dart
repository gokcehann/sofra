import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../features/pantry/data/ingredient_catalog.dart';
import '../../features/recipes/logic/recipe_matching_engine.dart';
import '../models/daily_log.dart';
import '../models/pantry_item.dart';
import '../models/recipe.dart';
import '../models/shopping_item.dart';
import '../models/substitution_rule.dart';
import '../models/user_profile.dart';
import '../seed/seed_data.dart';
import '../services/firestore_service.dart';

/// Root ChangeNotifier coordinating Firestore real-time streams and Person 2's
/// modules (Recipe Engine, Smart Substitution, Nutrition & Shopping actions).
class SofraAppProvider extends ChangeNotifier {
  SofraAppProvider({FirestoreService? firestoreService})
      : _firestore = firestoreService ?? FirestoreService() {
    _bootstrap();
  }

  final FirestoreService _firestore;

  int _currentTabIndex = 0;
  bool _isLoading = true;
  bool _firestoreConnected = false;
  bool _isDemoMode = false;
  bool _isOnboardingAllergies = false;

  late String _userId = _firestore.currentUserId;
  UserProfile _userProfile = SeedData.defaultUserProfile(SeedData.defaultUserId);
  List<Recipe> _recipes = List<Recipe>.from(SeedData.recipes);
  List<SubstitutionRule> _substitutionRules =
      List<SubstitutionRule>.from(SeedData.substitutionRules);
  List<PantryItem> _pantryItems =
      SeedData.defaultPantryItems(SeedData.defaultUserId);
  List<DailyLog> _dailyLogs = SeedData.defaultDailyLogs(SeedData.defaultUserId);
  List<ShoppingItem> _shoppingItems = [];

  RecipeFilterCriteria _filterCriteria = const RecipeFilterCriteria();

  /// Active user-selected substitutions: `recipeId -> { missingIngredientKey -> SubstitutionRule }`.
  final Map<String, Map<String, SubstitutionRule>> _appliedSubstitutions = {};

  StreamSubscription<User?>? _authSubscription;
  final List<StreamSubscription<dynamic>> _dataSubscriptions = [];

  // -------------------- GETTERS --------------------

  int get currentTabIndex => _currentTabIndex;
  bool get isLoading => _isLoading;
  bool get firestoreConnected => _firestoreConnected;
  bool get isDemoMode => _isDemoMode;
  bool get isOnboardingAllergies => _isOnboardingAllergies;
  bool get isAuthenticated => _firestore.currentUser != null;
  bool get canEnterApp =>
      (isAuthenticated || _isDemoMode) && !_isOnboardingAllergies;
  String get userId => _userId;
  UserProfile get userProfile => _userProfile;
  List<Recipe> get allRecipes => _recipes;
  List<SubstitutionRule> get substitutionRules => _substitutionRules;
  List<PantryItem> get pantryItems => _pantryItems;
  List<DailyLog> get dailyLogs => _dailyLogs;
  List<ShoppingItem> get shoppingItems => _shoppingItems;
  RecipeFilterCriteria get filterCriteria => _filterCriteria;

  int get availablePantryCount =>
      _pantryItems.where((item) => item.isAvailable).length;

  Set<String> get availablePantryKeys => _pantryItems
      .where((item) => item.isAvailable)
      .map((item) => item.ingredientKey)
      .toSet();

  Map<String, PantryItem> get pantryByKey => {
        for (final item in _pantryItems) item.ingredientKey: item,
      };

  /// Always returns the standard basic kitchen staples merged with the user's
  /// Firestore pantry records (plus any custom `isBasic` items added by user).
  /// Staples not yet saved in Firestore appear with `isAvailable: false` until toggled.
  List<PantryItem> get basicPantryItems {
    final byKey = pantryByKey;
    final merged = <PantryItem>[];
    final seenKeys = <String>{};

    for (final staple in IngredientCatalog.basicStaples) {
      seenKeys.add(staple.ingredientKey);
      final existing = byKey[staple.ingredientKey];
      if (existing != null) {
        merged.add(existing);
      } else {
        merged.add(
          PantryItem(
            id: '${_userId}_${staple.ingredientKey}',
            userId: _userId,
            ingredientKey: staple.ingredientKey,
            name: staple.name,
            category: staple.category,
            storageLocation: staple.defaultStorage,
            isBasic: true,
            isAvailable: false,
          ),
        );
      }
    }

    for (final item in _pantryItems) {
      if (item.isBasic && !seenKeys.contains(item.ingredientKey)) {
        seenKeys.add(item.ingredientKey);
        merged.add(item);
      }
    }
    return merged;
  }

  List<RecipeMatchResult> get matchedRecipes =>
      RecipeMatchingEngine.rankAndFilter(
        recipes: _recipes,
        pantryItems: _pantryItems,
        substitutionRules: _substitutionRules,
        criteria: _filterCriteria,
        userAllergens: _userProfile.allergens,
        appliedByRecipe: _appliedSubstitutions,
      );

  RecipeMatchResult evaluateRecipe(Recipe recipe) {
    return RecipeMatchingEngine.evaluateRecipe(
      recipe: recipe,
      availablePantryKeys: availablePantryKeys,
      allRules: _substitutionRules,
      appliedSubstitutions: _appliedSubstitutions[recipe.id] ?? const {},
    );
  }

  List<RecipeMatchResult> previewFilter(RecipeFilterCriteria draftCriteria) {
    return RecipeMatchingEngine.rankAndFilter(
      recipes: _recipes,
      pantryItems: _pantryItems,
      substitutionRules: _substitutionRules,
      criteria: draftCriteria,
      userAllergens: _userProfile.allergens,
      appliedByRecipe: _appliedSubstitutions,
    );
  }

  bool isFavorite(String recipeId) =>
      _userProfile.favoriteRecipeIds.contains(recipeId);

  bool isInShoppingList(String ingredientKey) => _shoppingItems
      .any((item) => item.ingredientKey == ingredientKey && !item.isChecked);

  // -------------------- NAVIGATION & FILTERS --------------------

  void setTabIndex(int index) {
    if (_currentTabIndex == index) return;
    _currentTabIndex = index;
    notifyListeners();
  }

  void updateSearchQuery(String query) {
    _filterCriteria = _filterCriteria.copyWith(searchQuery: query);
    notifyListeners();
  }

  void toggleQuickTag(String? tag) {
    if (tag == null || _filterCriteria.quickTag == tag) {
      _filterCriteria = _filterCriteria.copyWith(clearQuickTag: true);
    } else {
      _filterCriteria = _filterCriteria.copyWith(quickTag: tag);
    }
    notifyListeners();
  }

  void applyFilterCriteria(RecipeFilterCriteria criteria) {
    _filterCriteria = criteria;
    notifyListeners();
  }

  // -------------------- SMART SUBSTITUTIONS --------------------

  void applySubstitution({
    required String recipeId,
    required String missingIngredientKey,
    required SubstitutionRule rule,
  }) {
    _appliedSubstitutions.putIfAbsent(recipeId, () => {});
    _appliedSubstitutions[recipeId]![missingIngredientKey] = rule;
    notifyListeners();
  }

  void removeSubstitution({
    required String recipeId,
    required String missingIngredientKey,
  }) {
    _appliedSubstitutions[recipeId]?.remove(missingIngredientKey);
    notifyListeners();
  }

  // -------------------- MUTATIONS (FIRESTORE + OPTIMISTIC) --------------------

  Future<void> toggleFavorite(String recipeId) async {
    final currentlyFav = isFavorite(recipeId);
    final updated = List<String>.from(_userProfile.favoriteRecipeIds);
    if (currentlyFav) {
      updated.remove(recipeId);
    } else {
      updated.add(recipeId);
    }
    _userProfile = _userProfile.copyWith(favoriteRecipeIds: updated);
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.toggleFavoriteRecipe(
        userId: _userId,
        recipeId: recipeId,
        isCurrentlyFavorite: currentlyFav,
      );
    } catch (e) {
      debugPrint('toggleFavorite Firestore sync deferred: $e');
    }
  }

  Future<void> addIngredientsToShoppingList({
    required List<RecipeIngredient> ingredients,
    required String sourceRecipeId,
    double scaleFactor = 1.0,
  }) async {
    if (ingredients.isEmpty) return;

    // Optimistic local update
    final now = DateTime.now();
    for (final ing in ingredients) {
      final docId = '${_userId}_${ing.ingredientKey}';
      final existsIdx = _shoppingItems.indexWhere((i) => i.id == docId);
      final newItem = ShoppingItem(
        id: docId,
        userId: _userId,
        ingredientKey: ing.ingredientKey,
        name: ing.name,
        amountNote: ing.formattedAmount(scaleFactor),
        isChecked: false,
        sourceRecipeId: sourceRecipeId,
        createdAt: now,
      );
      if (existsIdx >= 0) {
        _shoppingItems[existsIdx] = newItem;
      } else {
        _shoppingItems.insert(0, newItem);
      }
    }
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.addShoppingItems(
        userId: _userId,
        ingredients: ingredients,
        sourceRecipeId: sourceRecipeId,
        scaleFactor: scaleFactor,
      );
    } catch (e) {
      debugPrint('addShoppingItems Firestore sync deferred: $e');
    }
  }

  /// Adds or updates a manual shopping item with normalized `ingredientKey`.
  Future<void> addManualShoppingItem({
    required String ingredientKey,
    required String name,
    String amountNote = '',
  }) async {
    final normalizedKey = ingredientKey.trim().toLowerCase();
    final trimmedName = name.trim();
    if (normalizedKey.isEmpty || trimmedName.isEmpty) return;

    final safeAmount = amountNote.trim().length > 80
        ? amountNote.trim().substring(0, 80)
        : amountNote.trim();
    final docId = '${_userId}_$normalizedKey';
    final now = DateTime.now();

    final newItem = ShoppingItem(
      id: docId,
      userId: _userId,
      ingredientKey: normalizedKey,
      name: trimmedName,
      amountNote: safeAmount,
      isChecked: false,
      sourceRecipeId: null,
      createdAt: now,
    );

    final idx = _shoppingItems.indexWhere(
      (i) => i.id == docId || i.ingredientKey == normalizedKey,
    );
    if (idx >= 0) {
      _shoppingItems[idx] = newItem;
    } else {
      _shoppingItems.insert(0, newItem);
    }
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.upsertShoppingItem(newItem);
    } catch (e) {
      debugPrint('addManualShoppingItem Firestore sync deferred: $e');
    }
  }

  /// Toggles checked state of a single shopping item.
  Future<void> toggleShoppingItem(ShoppingItem item) async {
    final updated = ShoppingItem(
      id: item.id,
      userId: _userId,
      ingredientKey: item.ingredientKey,
      name: item.name,
      amountNote: item.amountNote,
      isChecked: !item.isChecked,
      sourceRecipeId:
          (item.sourceRecipeId != null && item.sourceRecipeId!.trim().isNotEmpty)
              ? item.sourceRecipeId!.trim()
              : null,
      createdAt: item.createdAt,
    );

    final idx = _shoppingItems.indexWhere((i) => i.id == item.id);
    if (idx >= 0) {
      _shoppingItems[idx] = updated;
      notifyListeners();
    }

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.upsertShoppingItem(updated);
    } catch (e) {
      debugPrint('toggleShoppingItem Firestore sync deferred: $e');
    }
  }

  /// Marks all shopping items as checked or unchecked.
  Future<void> setAllShoppingItemsChecked(bool isChecked) async {
    final updatedList = <ShoppingItem>[];
    for (var i = 0; i < _shoppingItems.length; i++) {
      final item = _shoppingItems[i];
      if (item.isChecked == isChecked) continue;
      final updated = ShoppingItem(
        id: item.id,
        userId: _userId,
        ingredientKey: item.ingredientKey,
        name: item.name,
        amountNote: item.amountNote,
        isChecked: isChecked,
        sourceRecipeId: (item.sourceRecipeId != null &&
                item.sourceRecipeId!.trim().isNotEmpty)
            ? item.sourceRecipeId!.trim()
            : null,
        createdAt: item.createdAt,
      );
      _shoppingItems[i] = updated;
      updatedList.add(updated);
    }
    if (updatedList.isEmpty) return;
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.setShoppingItemsChecked(updatedList);
    } catch (e) {
      debugPrint('setAllShoppingItemsChecked Firestore sync deferred: $e');
    }
  }

  /// Deletes a single shopping item from local state and Firestore.
  Future<void> deleteShoppingItem(ShoppingItem item) async {
    _shoppingItems.removeWhere((i) => i.id == item.id);
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.deleteShoppingItem(item.id);
    } catch (e) {
      debugPrint('deleteShoppingItem Firestore sync deferred: $e');
    }
  }

  /// Restores a previously deleted shopping item (used for Undo).
  Future<void> restoreShoppingItem(ShoppingItem item) async {
    final idx = _shoppingItems.indexWhere((i) => i.id == item.id);
    if (idx >= 0) {
      _shoppingItems[idx] = item;
    } else {
      _shoppingItems.insert(0, item);
    }
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.upsertShoppingItem(item);
    } catch (e) {
      debugPrint('restoreShoppingItem Firestore sync deferred: $e');
    }
  }

  /// Clears either only checked items or the entire shopping list.
  Future<void> clearShoppingList({required bool onlyChecked}) async {
    final toRemove = onlyChecked
        ? _shoppingItems.where((i) => i.isChecked).toList()
        : List<ShoppingItem>.from(_shoppingItems);
    if (toRemove.isEmpty) return;

    final ids = toRemove.map((i) => i.id).toList();
    _shoppingItems.removeWhere((i) => ids.contains(i.id));
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.deleteShoppingItems(ids);
    } catch (e) {
      debugPrint('clearShoppingList Firestore sync deferred: $e');
    }
  }

  /// Transfers all checked shopping items into `pantry` (`isAvailable: true`)
  /// using `IngredientCatalog` for category, storageLocation, and `isBasic`,
  /// then removes them from `shopping_list`. Returns count of transferred items.
  Future<int> transferCheckedToPantry() async {
    final checkedItems = _shoppingItems.where((i) => i.isChecked).toList();
    if (checkedItems.isEmpty) return 0;

    final now = DateTime.now();
    final pantryUpserts = <PantryItem>[];
    final existingByKey = pantryByKey;

    for (final sItem in checkedItems) {
      final catalogMatch = IngredientCatalog.findMatch(sItem.ingredientKey) ??
          IngredientCatalog.findMatch(sItem.name);
      final existingPantry = existingByKey[sItem.ingredientKey];

      final isBasic = catalogMatch?.isBasic ?? existingPantry?.isBasic ?? false;
      final category =
          catalogMatch?.category ?? existingPantry?.category ?? 'Genel';
      final storageLocation = catalogMatch?.defaultStorage ??
          existingPantry?.storageLocation ??
          'Kiler';

      final pantryDocId = '${_userId}_${sItem.ingredientKey}';
      final pantryItem = PantryItem(
        id: pantryDocId,
        userId: _userId,
        ingredientKey: sItem.ingredientKey,
        name: sItem.name,
        category: category,
        storageLocation: storageLocation,
        isBasic: isBasic,
        isAvailable: true,
        updatedAt: now,
      );

      final idx = _pantryItems.indexWhere(
        (p) => p.id == pantryDocId || p.ingredientKey == sItem.ingredientKey,
      );
      if (idx >= 0) {
        _pantryItems[idx] = pantryItem;
      } else {
        _pantryItems.insert(0, pantryItem);
      }
      pantryUpserts.add(pantryItem);
    }

    final checkedIds = checkedItems.map((i) => i.id).toList();
    _shoppingItems.removeWhere((i) => checkedIds.contains(i.id));
    notifyListeners();

    if (!_firestore.isSignedIn) return checkedItems.length;
    try {
      await _firestore.upsertMultiplePantryItems(pantryUpserts);
    } catch (e) {
      debugPrint('transferCheckedToPantry pantry sync deferred: $e');
    }

    try {
      await _firestore.deleteShoppingItems(checkedIds);
    } catch (e) {
      debugPrint('transferCheckedToPantry shopping delete deferred: $e');
    }

    return checkedItems.length;
  }

  Future<void> logMealFromRecipe({
    required Recipe recipe,
    required int servings,
    String? mealTypeOverride,
  }) async {
    final now = DateTime.now();
    final mealType = mealTypeOverride ?? _inferMealTypeFromHour(now.hour);
    final log = DailyLog(
      id: '${_userId}_${now.millisecondsSinceEpoch}',
      userId: _userId,
      dateKey: DailyLog.formatDateKey(now),
      loggedAt: now,
      mealType: mealType,
      title: recipe.title,
      recipeId: recipe.id,
      imageUrl: recipe.imageUrl,
      isPantryMatched: true,
      servings: servings,
      calories: recipe.caloriesPerServing * servings,
      proteinG: recipe.proteinG * servings,
      carbG: recipe.carbG * servings,
      fatG: recipe.fatG * servings,
    );
    await addDailyLog(log);
  }

  Future<void> addDailyLog(DailyLog log) async {
    _dailyLogs.insert(0, log);
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.addDailyLog(log);
    } catch (e) {
      debugPrint('addDailyLog Firestore sync deferred: $e');
    }
  }

  Future<void> deleteDailyLog(String logId) async {
    _dailyLogs.removeWhere((l) => l.id == logId);
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.deleteDailyLog(logId);
    } catch (e) {
      debugPrint('deleteDailyLog Firestore sync deferred: $e');
    }
  }

  Future<void> updateDailyCalorieGoal(int goal) async {
    _userProfile = _userProfile.copyWith(dailyCalorieGoal: goal);
    notifyListeners();
    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.updateUserCalorieGoal(
        userId: _userId,
        dailyCalorieGoal: goal,
      );
    } catch (e) {
      debugPrint('updateDailyCalorieGoal Firestore sync deferred: $e');
    }
  }

  Future<void> togglePantryItem(PantryItem item) async {
    final nextAvailable = !item.isAvailable;
    final updatedItem = PantryItem(
      id: item.id.isNotEmpty ? item.id : '${_userId}_${item.ingredientKey}',
      userId: _userId,
      ingredientKey: item.ingredientKey,
      name: item.name,
      category: item.category,
      storageLocation: item.storageLocation,
      isBasic: item.isBasic,
      isAvailable: nextAvailable,
      updatedAt: DateTime.now(),
    );

    final idx = _pantryItems.indexWhere(
      (p) => p.id == updatedItem.id || p.ingredientKey == updatedItem.ingredientKey,
    );
    if (idx >= 0) {
      _pantryItems[idx] = updatedItem;
    } else {
      _pantryItems.add(updatedItem);
    }
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.upsertPantryItem(updatedItem);
    } catch (e) {
      debugPrint('togglePantryItem Firestore sync deferred: $e');
    }
  }

  /// Adds a new pantry item or updates an existing one with the same
  /// `ingredientKey`, syncing optimistically to local state and Firestore.
  Future<void> addOrUpdatePantryItem({
    required String ingredientKey,
    required String name,
    required String category,
    required String storageLocation,
    bool isBasic = false,
    bool isAvailable = true,
  }) async {
    final normalizedKey = ingredientKey.trim().toLowerCase();
    if (normalizedKey.isEmpty || name.trim().isEmpty) return;

    final docId = '${_userId}_$normalizedKey';
    final item = PantryItem(
      id: docId,
      userId: _userId,
      ingredientKey: normalizedKey,
      name: name.trim(),
      category: category.trim().isEmpty ? 'Genel' : category.trim(),
      storageLocation:
          storageLocation.trim().isEmpty ? 'Kiler' : storageLocation.trim(),
      isBasic: isBasic,
      isAvailable: isAvailable,
      updatedAt: DateTime.now(),
    );

    final idx = _pantryItems.indexWhere(
      (p) => p.id == docId || p.ingredientKey == normalizedKey,
    );
    if (idx >= 0) {
      _pantryItems[idx] = item;
    } else {
      _pantryItems.insert(0, item);
    }
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.upsertPantryItem(item);
    } catch (e) {
      debugPrint('addOrUpdatePantryItem Firestore sync deferred: $e');
    }
  }

  /// Batch adds or updates multiple pantry items (used by Receipt OCR confirmation)
  /// without calling `.get()` or mutating `createdAt`.
  Future<int> addBatchPantryItems(
    List<({
      String ingredientKey,
      String name,
      String category,
      String storageLocation,
      bool isBasic,
    })> entries,
  ) async {
    if (entries.isEmpty) return 0;
    final now = DateTime.now();
    final toUpsert = <PantryItem>[];

    for (final entry in entries) {
      final normalizedKey = entry.ingredientKey.trim().toLowerCase();
      final trimmedName = entry.name.trim();
      if (normalizedKey.isEmpty || trimmedName.isEmpty) continue;

      final docId = '${_userId}_$normalizedKey';
      final item = PantryItem(
        id: docId,
        userId: _userId,
        ingredientKey: normalizedKey,
        name: trimmedName,
        category:
            entry.category.trim().isEmpty ? 'Genel' : entry.category.trim(),
        storageLocation: entry.storageLocation.trim().isEmpty
            ? 'Kiler'
            : entry.storageLocation.trim(),
        isBasic: entry.isBasic,
        isAvailable: true,
        updatedAt: now,
      );

      final idx = _pantryItems.indexWhere(
        (p) => p.id == docId || p.ingredientKey == normalizedKey,
      );
      if (idx >= 0) {
        _pantryItems[idx] = item;
      } else {
        _pantryItems.insert(0, item);
      }
      toUpsert.add(item);
    }

    if (toUpsert.isEmpty) return 0;
    notifyListeners();

    if (!_firestore.isSignedIn) return toUpsert.length;
    try {
      await _firestore.upsertMultiplePantryItems(toUpsert);
    } catch (e) {
      debugPrint('addBatchPantryItems Firestore sync deferred: $e');
    }
    return toUpsert.length;
  }

  /// Removes a pantry item from both local state and Firestore.
  Future<void> deletePantryItem(PantryItem item) async {
    _pantryItems.removeWhere((p) => p.id == item.id);
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.deletePantryItem(item.id);
    } catch (e) {
      debugPrint('deletePantryItem Firestore sync deferred: $e');
    }
  }

  /// Toggles all basic kitchen staples (`isBasic == true`) on or off together,
  /// creating Firestore documents for staples that were not yet stored.
  Future<void> setAllBasicPantryItems(bool isAvailable) async {
    final staples = basicPantryItems;
    final toUpsert = <PantryItem>[];
    final now = DateTime.now();

    for (final staple in staples) {
      if (staple.isAvailable == isAvailable &&
          _pantryItems.any((p) => p.ingredientKey == staple.ingredientKey)) {
        continue;
      }
      final updated = PantryItem(
        id: '${_userId}_${staple.ingredientKey}',
        userId: _userId,
        ingredientKey: staple.ingredientKey,
        name: staple.name,
        category: staple.category,
        storageLocation: staple.storageLocation,
        isBasic: true,
        isAvailable: isAvailable,
        updatedAt: now,
      );
      final idx = _pantryItems.indexWhere(
        (p) => p.id == updated.id || p.ingredientKey == updated.ingredientKey,
      );
      if (idx >= 0) {
        _pantryItems[idx] = updated;
      } else {
        _pantryItems.add(updated);
      }
      toUpsert.add(updated);
    }

    if (toUpsert.isEmpty) return;
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.upsertMultiplePantryItems(toUpsert);
    } catch (e) {
      debugPrint('setAllBasicPantryItems Firestore sync deferred: $e');
    }
  }

  // -------------------- AUTH & ALLERGEN SYNC (PERSON 1) --------------------

  /// Enters Demo / Guest mode and opens the Allergy Selection screen so the user
  /// can either pick allergens or tap "Şimdilik Atla" to reach the main app.
  void startDemoOnboarding() {
    _isDemoMode = true;
    _isOnboardingAllergies = true;
    _userId = SeedData.defaultUserId;
    _pantryItems = SeedData.defaultPantryItems(SeedData.defaultUserId);
    notifyListeners();
  }

  /// Enters Demo / Guest mode and goes straight to [MainShellScreen].
  void enterDemoModeDirectly() {
    _isDemoMode = true;
    _isOnboardingAllergies = false;
    _userId = SeedData.defaultUserId;
    _pantryItems = SeedData.defaultPantryItems(SeedData.defaultUserId);
    notifyListeners();
  }

  /// Cancels Demo onboarding and returns to the Login screen.
  void cancelDemoOnboarding() {
    _isDemoMode = false;
    _isOnboardingAllergies = false;
    notifyListeners();
  }

  /// Called right after a new Firebase Auth account is created so the user
  /// completes Step 2 (Allergy Selection) before entering [MainShellScreen].
  Future<void> beginPostRegisterOnboarding({
    required String uid,
    required String displayName,
    required String email,
  }) async {
    _isDemoMode = false;
    _isOnboardingAllergies = true;
    _userId = uid;
    _pantryItems = [];
    _shoppingItems = [];
    _userProfile = UserProfile(
      uid: uid,
      displayName: displayName.trim().isEmpty ? 'Mutfak Şefi' : displayName.trim(),
      email: email.trim(),
      allergens: const [],
      dailyCalorieGoal: _userProfile.dailyCalorieGoal,
      proteinGoalG: _userProfile.proteinGoalG,
      carbGoalG: _userProfile.carbGoalG,
      fatGoalG: _userProfile.fatGoalG,
      favoriteRecipeIds: const [],
    );
    notifyListeners();

    try {
      await _firestore.saveUserProfile(_userProfile);
    } catch (e) {
      debugPrint('saveUserProfile Firestore sync deferred: $e');
    }
  }

  /// Updates the user's allergen list both in local state and in Firestore.
  /// Clamps to max 30 entries per Firestore rules and catches errors safely.
  Future<void> updateUserAllergens(List<String> allergens) async {
    final cleaned = allergens
        .map((a) => a.trim().toLowerCase())
        .where((a) => a.isNotEmpty)
        .toSet()
        .take(30)
        .toList();
    _userProfile = _userProfile.copyWith(allergens: cleaned);
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.updateUserAllergens(
        userId: _userId,
        allergens: cleaned,
      );
    } catch (e) {
      debugPrint('updateUserAllergens Firestore sync deferred: $e');
    }
  }

  /// Updates the user's display name (max 80 chars) in local state, Firebase Auth
  /// (when signed in), and Firestore `users/{uid}` without touching `createdAt`.
  Future<void> updateDisplayName(String displayName) async {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return;
    final safeName = trimmed.length > 80 ? trimmed.substring(0, 80) : trimmed;

    _userProfile = _userProfile.copyWith(displayName: safeName);
    notifyListeners();

    try {
      await _firestore.currentUser?.updateDisplayName(safeName);
    } catch (_) {
      // Non-critical if offline or in Demo mode.
    }

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.updateUserDisplayName(
        userId: _userId,
        displayName: safeName,
      );
    } catch (e) {
      debugPrint('updateDisplayName Firestore sync deferred: $e');
    }
  }

  /// Updates calorie & macro goals within Firestore rule bounds and refreshes
  /// both Profile and Nutrition tabs live.
  Future<void> updateNutritionGoals({
    required int dailyCalorieGoal,
    required int proteinGoalG,
    required int carbGoalG,
    required int fatGoalG,
  }) async {
    final safeCal = dailyCalorieGoal.clamp(500, 10000);
    final safeProtein = proteinGoalG.clamp(0, 1000);
    final safeCarb = carbGoalG.clamp(0, 2000);
    final safeFat = fatGoalG.clamp(0, 500);

    _userProfile = _userProfile.copyWith(
      dailyCalorieGoal: safeCal,
      proteinGoalG: safeProtein,
      carbGoalG: safeCarb,
      fatGoalG: safeFat,
    );
    notifyListeners();

    if (!_firestore.isSignedIn) return;
    try {
      await _firestore.updateUserNutritionGoals(
        userId: _userId,
        dailyCalorieGoal: safeCal,
        proteinGoalG: safeProtein,
        carbGoalG: safeCarb,
        fatGoalG: safeFat,
      );
    } catch (e) {
      debugPrint('updateNutritionGoals Firestore sync deferred: $e');
    }
  }

  /// Completes the Allergy Selection step and enters [MainShellScreen].
  Future<void> completeAllergyOnboarding({
    required List<String> allergens,
  }) async {
    await updateUserAllergens(allergens);
    _isOnboardingAllergies = false;
    notifyListeners();
  }

  /// Signs out from Firebase Auth (or exits Demo mode) and resets local user
  /// state cleanly so switching accounts never leaks previous user data.
  Future<void> signOut() async {
    _isDemoMode = false;
    _isOnboardingAllergies = false;
    _currentTabIndex = 0;
    _userId = SeedData.defaultUserId;
    _userProfile = SeedData.defaultUserProfile(SeedData.defaultUserId);
    _pantryItems = SeedData.defaultPantryItems(SeedData.defaultUserId);
    _dailyLogs = SeedData.defaultDailyLogs(SeedData.defaultUserId);
    _shoppingItems = [];
    _appliedSubstitutions.clear();
    _filterCriteria = const RecipeFilterCriteria();
    notifyListeners();

    try {
      await _firestore.signOut();
    } catch (e) {
      debugPrint('signOut warning: $e');
    }
  }

  // -------------------- NUTRITION STATS HELPERS --------------------

  List<DailyLog> logsForDate(DateTime date) {
    final key = DailyLog.formatDateKey(date);
    return _dailyLogs.where((l) => l.dateKey == key).toList();
  }

  ({int calories, int protein, int carb, int fat}) totalsForDate(DateTime date) {
    final list = logsForDate(date);
    var cal = 0;
    var p = 0;
    var c = 0;
    var f = 0;
    for (final log in list) {
      cal += log.calories;
      p += log.proteinG;
      c += log.carbG;
      f += log.fatG;
    }
    return (calories: cal, protein: p, carb: c, fat: f);
  }

  /// Returns Mon..Sun daily calorie totals for the week containing [anchorDate].
  List<({DateTime date, int calories})> weeklyTotals(DateTime anchorDate) {
    final dayOnly = DateTime(anchorDate.year, anchorDate.month, anchorDate.day);
    final monday = dayOnly.subtract(Duration(days: dayOnly.weekday - 1));
    return List.generate(7, (i) {
      final d = monday.add(Duration(days: i));
      return (date: d, calories: totalsForDate(d).calories);
    });
  }

  int weeklyAverageCalories(DateTime anchorDate) {
    final week = weeklyTotals(anchorDate);
    final activeDays = week.where((d) => d.calories > 0).toList();
    if (activeDays.isEmpty) return 0;
    final sum = activeDays.fold<int>(0, (acc, d) => acc + d.calories);
    return (sum / activeDays.length).round();
  }

  int weeklyGoalCompliancePercent(DateTime anchorDate) {
    final avg = weeklyAverageCalories(anchorDate);
    final goal = _userProfile.dailyCalorieGoal;
    if (avg == 0 || goal <= 0) return 0;
    final ratio = 1.0 - ((avg - goal).abs() / goal);
    return (ratio.clamp(0.0, 1.0) * 100).round();
  }

  // -------------------- INTERNAL STREAM BINDING --------------------

  Future<void> _bootstrap() async {
    _isLoading = true;
    notifyListeners();

    _userId = _firestore.currentUserId;

    // Only attach live Firestore streams once Firebase Auth has a signed-in user
    // (firestore.rules strictly requires request.auth != null).
    // Real authenticated users start with their live Firestore pantry (not demo seed data).
    if (_firestore.isSignedIn) {
      _pantryItems = [];
      _shoppingItems = [];
      _dailyLogs = [];
      _bindUserStreams(_userId);
    }

    _authSubscription = _firestore.authStateChanges().listen((user) {
      if (user == null) {
        if (_dataSubscriptions.isNotEmpty || _firestoreConnected) {
          _handleSignedOut();
        }
        notifyListeners();
        return;
      }

      _isDemoMode = false;
      if (_userProfile.uid != user.uid) {
        _userProfile = UserProfile(
          uid: user.uid,
          displayName: (user.displayName != null &&
                  user.displayName!.trim().isNotEmpty)
              ? user.displayName!.trim()
              : _userProfile.displayName,
          email: user.email ?? _userProfile.email,
          allergens: _userProfile.allergens,
          dailyCalorieGoal: _userProfile.dailyCalorieGoal,
          proteinGoalG: _userProfile.proteinGoalG,
          carbGoalG: _userProfile.carbGoalG,
          fatGoalG: _userProfile.fatGoalG,
          favoriteRecipeIds: _userProfile.favoriteRecipeIds,
        );
      }

      if (user.uid != _userId || _dataSubscriptions.isEmpty) {
        _userId = user.uid;
        _pantryItems = [];
        _shoppingItems = [];
        _dailyLogs = [];
        _rebindForSignedInUser(user.uid);
      }
      notifyListeners();
    });

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _cancelDataSubscriptions() async {
    for (final sub in _dataSubscriptions) {
      await sub.cancel();
    }
    _dataSubscriptions.clear();
  }

  Future<void> _handleSignedOut() async {
    await _cancelDataSubscriptions();
    _userId = SeedData.defaultUserId;
    _firestoreConnected = false;
    _userProfile = SeedData.defaultUserProfile(SeedData.defaultUserId);
    _pantryItems = SeedData.defaultPantryItems(SeedData.defaultUserId);
    _dailyLogs = SeedData.defaultDailyLogs(SeedData.defaultUserId);
    _shoppingItems = [];
    notifyListeners();
  }

  Future<void> _rebindForSignedInUser(String uid) async {
    await _cancelDataSubscriptions();
    _bindUserStreams(uid);
    notifyListeners();
  }

  void _bindUserStreams(String uid) {
    _dataSubscriptions.add(
      _firestore.streamRecipes().listen(
        (list) {
          if (list.isNotEmpty) {
            _recipes = list;
            _firestoreConnected = true;
            notifyListeners();
          }
        },
        onError: (Object e) => debugPrint('recipes stream fallback: $e'),
      ),
    );

    _dataSubscriptions.add(
      _firestore.streamSubstitutions().listen(
        (list) {
          if (list.isNotEmpty) {
            _substitutionRules = list;
            notifyListeners();
          }
        },
        onError: (Object e) => debugPrint('substitutions stream fallback: $e'),
      ),
    );

    _dataSubscriptions.add(
      _firestore.streamPantry(uid).listen(
        (list) {
          final isRealUser = !_isDemoMode && uid != SeedData.defaultUserId;
          if (isRealUser || list.isNotEmpty) {
            _pantryItems = list;
            notifyListeners();
          }
        },
        onError: (Object e) => debugPrint('pantry stream fallback: $e'),
      ),
    );

    _dataSubscriptions.add(
      _firestore.streamUserProfile(uid).listen(
        (profile) {
          if (profile != null) {
            _userProfile = profile;
            notifyListeners();
          }
        },
        onError: (Object e) => debugPrint('userProfile stream fallback: $e'),
      ),
    );

    _dataSubscriptions.add(
      _firestore.streamDailyLogs(uid).listen(
        (list) {
          if (list.isNotEmpty) {
            _dailyLogs = list;
            notifyListeners();
          }
        },
        onError: (Object e) => debugPrint('dailyLogs stream fallback: $e'),
      ),
    );

    _dataSubscriptions.add(
      _firestore.streamShoppingList(uid).listen(
        (list) {
          _shoppingItems = list;
          notifyListeners();
        },
        onError: (Object e) => debugPrint('shoppingList stream fallback: $e'),
      ),
    );
  }

  static String _inferMealTypeFromHour(int hour) {
    if (hour < 11) return 'KAHVALTI';
    if (hour < 15) return 'ÖĞLE';
    if (hour < 18) return 'ARA ÖĞÜN';
    return 'AKŞAM';
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    for (final sub in _dataSubscriptions) {
      sub.cancel();
    }
    super.dispose();
  }
}

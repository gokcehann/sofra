import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/daily_log.dart';
import '../models/pantry_item.dart';
import '../models/recipe.dart';
import '../models/shopping_item.dart';
import '../models/substitution_rule.dart';
import '../models/user_profile.dart';
import '../seed/seed_data.dart';

/// Unified Cloud Firestore service for the 6 shared Kiler & Sofra collections:
/// `users`, `pantry`, `recipes`, `substitutions`, `daily_logs`, `shopping_list`.
///
/// Offline persistence is enabled so reads/writes work smoothly in the kitchen
/// even without internet, syncing automatically when connectivity returns.
class FirestoreService {
  FirestoreService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  static const String usersCol = 'users';
  static const String pantryCol = 'pantry';
  static const String recipesCol = 'recipes';
  static const String substitutionsCol = 'substitutions';
  static const String dailyLogsCol = 'daily_logs';
  static const String shoppingListCol = 'shopping_list';

  User? get currentUser => _auth.currentUser;

  bool get isSignedIn => _auth.currentUser != null;

  String get currentUserId =>
      _auth.currentUser?.uid ?? SeedData.defaultUserId;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<void> signOut() => _auth.signOut();

  /// Configures Firestore offline cache once at startup.
  static void configureOfflinePersistence() {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  /// Ensures user-owned starter documents exist once authenticated.
  /// Global catalog (`recipes`, `substitutions`) writes require admin privileges,
  /// so catalog seeding is isolated and falls back gracefully to local seed data.
  Future<bool> seedIfEmpty(String userId) async {
    if (_auth.currentUser == null) {
      return false;
    }

    var synced = false;

    // 1. User-owned starter data (permitted by firestore.rules for signed-in owner)
    try {
      final userDoc = await _db.collection(usersCol).doc(userId).get();
      if (!userDoc.exists) {
        await _db
            .collection(usersCol)
            .doc(userId)
            .set(SeedData.defaultUserProfile(userId).toFirestore());
      }

      final pantrySnap = await _db
          .collection(pantryCol)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();
      if (pantrySnap.docs.isEmpty) {
        final batch = _db.batch();
        for (final item in SeedData.defaultPantryItems(userId)) {
          batch.set(_db.collection(pantryCol).doc(item.id), item.toFirestore());
        }
        await batch.commit();
      }

      final logsSnap = await _db
          .collection(dailyLogsCol)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();
      if (logsSnap.docs.isEmpty) {
        final batch = _db.batch();
        for (final log in SeedData.defaultDailyLogs(userId)) {
          batch.set(
            _db.collection(dailyLogsCol).doc(log.id),
            log.toFirestore(),
          );
        }
        await batch.commit();
      }
      synced = true;
    } catch (e) {
      debugPrint('User Firestore seed skipped (using local cache fallback): $e');
    }

    // 2. Global catalog (recipes & substitutions) — only succeeds for admin accounts
    try {
      final recipesSnap = await _db.collection(recipesCol).limit(1).get();
      if (recipesSnap.docs.isEmpty) {
        final batch = _db.batch();
        for (final recipe in SeedData.recipes) {
          batch.set(
            _db.collection(recipesCol).doc(recipe.id),
            recipe.toFirestore(),
          );
        }
        await batch.commit();
      }

      final subsSnap = await _db.collection(substitutionsCol).limit(1).get();
      if (subsSnap.docs.isEmpty) {
        final batch = _db.batch();
        for (final rule in SeedData.substitutionRules) {
          batch.set(
            _db.collection(substitutionsCol).doc(rule.id),
            rule.toFirestore(),
          );
        }
        await batch.commit();
      }
    } catch (e) {
      debugPrint('Global catalog seed skipped (read-only for standard users): $e');
    }

    return synced;
  }

  // -------------------- STREAMS --------------------

  Stream<List<Recipe>> streamRecipes() {
    return _db.collection(recipesCol).snapshots().map(
          (snap) => snap.docs.map(Recipe.fromFirestore).toList(),
        );
  }

  Stream<List<SubstitutionRule>> streamSubstitutions() {
    return _db.collection(substitutionsCol).snapshots().map(
          (snap) => snap.docs.map(SubstitutionRule.fromFirestore).toList(),
        );
  }

  Stream<List<PantryItem>> streamPantry(String userId) {
    return _db
        .collection(pantryCol)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => snap.docs.map(PantryItem.fromFirestore).toList());
  }

  Stream<UserProfile?> streamUserProfile(String userId) {
    return _db.collection(usersCol).doc(userId).snapshots().map(
          (doc) => doc.exists ? UserProfile.fromFirestore(doc) : null,
        );
  }

  Stream<List<DailyLog>> streamDailyLogs(String userId) {
    return _db
        .collection(dailyLogsCol)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final logs = snap.docs.map(DailyLog.fromFirestore).toList();
      logs.sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
      return logs;
    });
  }

  Stream<List<ShoppingItem>> streamShoppingList(String userId) {
    return _db
        .collection(shoppingListCol)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final items = snap.docs.map(ShoppingItem.fromFirestore).toList();
      items.sort(
        (a, b) => (b.createdAt ?? DateTime(2000))
            .compareTo(a.createdAt ?? DateTime(2000)),
      );
      return items;
    });
  }

  // -------------------- MUTATIONS --------------------

  Future<void> toggleFavoriteRecipe({
    required String userId,
    required String recipeId,
    required bool isCurrentlyFavorite,
  }) async {
    await _db.collection(usersCol).doc(userId).set(
      {
        'favoriteRecipeIds': isCurrentlyFavorite
            ? FieldValue.arrayRemove([recipeId])
            : FieldValue.arrayUnion([recipeId]),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> addShoppingItems({
    required String userId,
    required List<RecipeIngredient> ingredients,
    required String sourceRecipeId,
    double scaleFactor = 1.0,
  }) async {
    final batch = _db.batch();
    for (final ing in ingredients) {
      final docId = '${userId}_${ing.ingredientKey}';
      final item = ShoppingItem(
        id: docId,
        userId: userId,
        ingredientKey: ing.ingredientKey,
        name: ing.name,
        amountNote: ing.formattedAmount(scaleFactor),
        isChecked: false,
        sourceRecipeId: sourceRecipeId,
        createdAt: DateTime.now(),
      );
      batch.set(
        _db.collection(shoppingListCol).doc(docId),
        item.toFirestore(),
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  /// Creates or updates a single shopping item without calling `.get()` first
  /// and without mutating `createdAt`.
  /// - Omits `sourceRecipeId` when null or empty (rule requires non-empty string).
  /// - Clamps `amountNote` to max 80 chars and never sends null.
  Future<void> upsertShoppingItem(ShoppingItem item) async {
    final safeAmount = item.amountNote.trim().length > 80
        ? item.amountNote.trim().substring(0, 80)
        : item.amountNote.trim();
    final safeSourceId = item.sourceRecipeId?.trim();
    final data = <String, dynamic>{
      'userId': item.userId,
      'ingredientKey': item.ingredientKey,
      'name': item.name,
      'amountNote': safeAmount,
      'isChecked': item.isChecked,
      if (safeSourceId != null && safeSourceId.isNotEmpty)
        'sourceRecipeId': safeSourceId,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    };
    await _db
        .collection(shoppingListCol)
        .doc(item.id)
        .set(data, SetOptions(merge: true));
  }

  /// Batch updates `isChecked` across multiple shopping items using
  /// `SetOptions(merge: true)` without `.get()` or touching `createdAt`.
  Future<void> setShoppingItemsChecked(List<ShoppingItem> items) async {
    if (items.isEmpty) return;
    final batch = _db.batch();
    final now = Timestamp.fromDate(DateTime.now());
    for (final item in items) {
      final safeAmount = item.amountNote.trim().length > 80
          ? item.amountNote.trim().substring(0, 80)
          : item.amountNote.trim();
      final safeSourceId = item.sourceRecipeId?.trim();
      batch.set(
        _db.collection(shoppingListCol).doc(item.id),
        {
          'userId': item.userId,
          'ingredientKey': item.ingredientKey,
          'name': item.name,
          'amountNote': safeAmount,
          'isChecked': item.isChecked,
          if (safeSourceId != null && safeSourceId.isNotEmpty)
            'sourceRecipeId': safeSourceId,
          'updatedAt': now,
        },
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  Future<void> deleteShoppingItem(String itemId) async {
    await _db.collection(shoppingListCol).doc(itemId).delete();
  }

  Future<void> deleteShoppingItems(List<String> itemIds) async {
    if (itemIds.isEmpty) return;
    final batch = _db.batch();
    for (final id in itemIds) {
      batch.delete(_db.collection(shoppingListCol).doc(id));
    }
    await batch.commit();
  }

  Future<void> addDailyLog(DailyLog log) async {
    final docRef = log.id.isEmpty
        ? _db.collection(dailyLogsCol).doc()
        : _db.collection(dailyLogsCol).doc(log.id);
    await docRef.set(log.toFirestore());
  }

  Future<void> deleteDailyLog(String logId) async {
    await _db.collection(dailyLogsCol).doc(logId).delete();
  }

  Future<void> updateUserCalorieGoal({
    required String userId,
    required int dailyCalorieGoal,
  }) async {
    await _db.collection(usersCol).doc(userId).set(
      {'dailyCalorieGoal': dailyCalorieGoal},
      SetOptions(merge: true),
    );
  }

  Future<void> togglePantryItemAvailability({
    required String itemId,
    required bool isAvailable,
  }) async {
    await _db.collection(pantryCol).doc(itemId).update({
      'isAvailable': isAvailable,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  /// Creates or updates a pantry item without calling `.get()` first so that
  /// `resource.data.userId == request.auth.uid` read rules never trigger
  /// PERMISSION_DENIED on non-existent docs, and `createdAt` is never mutated.
  Future<void> upsertPantryItem(PantryItem item) async {
    final data = <String, dynamic>{
      'userId': item.userId,
      'ingredientKey': item.ingredientKey,
      'name': item.name,
      'category': item.category,
      'storageLocation': item.storageLocation,
      'isBasic': item.isBasic,
      'isAvailable': item.isAvailable,
      'updatedAt': Timestamp.fromDate(item.updatedAt ?? DateTime.now()),
    };
    await _db
        .collection(pantryCol)
        .doc(item.id)
        .set(data, SetOptions(merge: true));
  }

  Future<void> deletePantryItem(String itemId) async {
    await _db.collection(pantryCol).doc(itemId).delete();
  }

  Future<void> setMultiplePantryAvailability({
    required List<String> itemIds,
    required bool isAvailable,
  }) async {
    if (itemIds.isEmpty) return;
    final batch = _db.batch();
    final now = Timestamp.fromDate(DateTime.now());
    for (final itemId in itemIds) {
      batch.update(
        _db.collection(pantryCol).doc(itemId),
        {
          'isAvailable': isAvailable,
          'updatedAt': now,
        },
      );
    }
    await batch.commit();
  }

  /// Batch upserts multiple pantry items without `.get()` or mutating `createdAt`.
  Future<void> upsertMultiplePantryItems(List<PantryItem> items) async {
    if (items.isEmpty) return;
    final batch = _db.batch();
    final now = Timestamp.fromDate(DateTime.now());
    for (final item in items) {
      batch.set(
        _db.collection(pantryCol).doc(item.id),
        {
          'userId': item.userId,
          'ingredientKey': item.ingredientKey,
          'name': item.name,
          'category': item.category,
          'storageLocation': item.storageLocation,
          'isBasic': item.isBasic,
          'isAvailable': item.isAvailable,
          'updatedAt': now,
        },
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    final docRef = _db.collection(usersCol).doc(profile.uid);
    final data = <String, dynamic>{
      ...profile.toFirestore(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    try {
      final snap = await docRef.get();
      if (!snap.exists) {
        data['createdAt'] = FieldValue.serverTimestamp();
      }
    } catch (_) {
      // If read fails, avoid writing createdAt so createdAtImmutable cannot fail.
    }

    await docRef.set(data, SetOptions(merge: true));
  }

  Future<void> updateUserAllergens({
    required String userId,
    required List<String> allergens,
  }) async {
    final safeAllergens = allergens.take(30).toList();
    await _db.collection(usersCol).doc(userId).set(
      {
        'allergens': safeAllergens,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  /// Updates only `displayName` (0..80 chars) and `updatedAt` without touching
  /// `createdAt` or adding disallowed fields.
  Future<void> updateUserDisplayName({
    required String userId,
    required String displayName,
  }) async {
    final trimmed = displayName.trim();
    final safeName = trimmed.length > 80 ? trimmed.substring(0, 80) : trimmed;
    await _db.collection(usersCol).doc(userId).set(
      {
        'displayName': safeName,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  /// Updates daily calorie & macro goals within Firestore rule bounds,
  /// without touching `createdAt`.
  Future<void> updateUserNutritionGoals({
    required String userId,
    required int dailyCalorieGoal,
    required int proteinGoalG,
    required int carbGoalG,
    required int fatGoalG,
  }) async {
    await _db.collection(usersCol).doc(userId).set(
      {
        'dailyCalorieGoal': dailyCalorieGoal.clamp(500, 10000),
        'proteinGoalG': proteinGoalG.clamp(0, 1000),
        'carbGoalG': carbGoalG.clamp(0, 2000),
        'fatGoalG': fatGoalG.clamp(0, 500),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}

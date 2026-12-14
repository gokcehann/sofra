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

  bool get isSignedIn => _auth.currentUser != null;

  String get currentUserId =>
      _auth.currentUser?.uid ?? SeedData.defaultUserId;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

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
}

import 'package:cloud_firestore/cloud_firestore.dart';

class PantryItem {
  const PantryItem({
    required this.id,
    required this.userId,
    required this.ingredientKey,
    required this.name,
    required this.category,
    this.storageLocation = 'Kiler',
    this.isBasic = false,
    this.isAvailable = true,
    this.updatedAt,
  });

  final String id;
  final String userId;

  /// Normalized key shared across `pantry`, `recipes`, `substitutions`,
  /// and `shopping_list` (e.g., `tavuk_gogsu`, `sivi_krema`, `zeytinyagi`).
  final String ingredientKey;
  final String name;
  final String category;
  final String storageLocation;
  final bool isBasic;
  final bool isAvailable;
  final DateTime? updatedAt;

  factory PantryItem.fromMap(String id, Map<String, dynamic> data) {
    final rawUpdated = data['updatedAt'];
    return PantryItem(
      id: id,
      userId: data['userId'] as String? ?? '',
      ingredientKey: data['ingredientKey'] as String? ?? '',
      name: data['name'] as String? ?? '',
      category: data['category'] as String? ?? 'Genel',
      storageLocation: data['storageLocation'] as String? ?? 'Kiler',
      isBasic: data['isBasic'] as bool? ?? false,
      isAvailable: data['isAvailable'] as bool? ?? true,
      updatedAt: rawUpdated is Timestamp ? rawUpdated.toDate() : null,
    );
  }

  factory PantryItem.fromFirestore(DocumentSnapshot doc) {
    return PantryItem.fromMap(
      doc.id,
      doc.data() as Map<String, dynamic>? ?? const {},
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'ingredientKey': ingredientKey,
      'name': name,
      'category': category,
      'storageLocation': storageLocation,
      'isBasic': isBasic,
      'isAvailable': isAvailable,
      'updatedAt': Timestamp.fromDate(updatedAt ?? DateTime.now()),
    };
  }

  PantryItem copyWith({
    bool? isAvailable,
    String? storageLocation,
  }) {
    return PantryItem(
      id: id,
      userId: userId,
      ingredientKey: ingredientKey,
      name: name,
      category: category,
      storageLocation: storageLocation ?? this.storageLocation,
      isBasic: isBasic,
      isAvailable: isAvailable ?? this.isAvailable,
      updatedAt: DateTime.now(),
    );
  }
}

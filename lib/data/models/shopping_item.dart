import 'package:cloud_firestore/cloud_firestore.dart';

class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.userId,
    required this.ingredientKey,
    required this.name,
    this.amountNote = '',
    this.isChecked = false,
    this.sourceRecipeId,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String ingredientKey;
  final String name;
  final String amountNote;
  final bool isChecked;
  final String? sourceRecipeId;
  final DateTime? createdAt;

  factory ShoppingItem.fromMap(String id, Map<String, dynamic> data) {
    final rawCreated = data['createdAt'];
    return ShoppingItem(
      id: id,
      userId: data['userId'] as String? ?? '',
      ingredientKey: data['ingredientKey'] as String? ?? '',
      name: data['name'] as String? ?? '',
      amountNote: data['amountNote'] as String? ?? '',
      isChecked: data['isChecked'] as bool? ?? false,
      sourceRecipeId: data['sourceRecipeId'] as String?,
      createdAt: rawCreated is Timestamp ? rawCreated.toDate() : null,
    );
  }

  factory ShoppingItem.fromFirestore(DocumentSnapshot doc) {
    return ShoppingItem.fromMap(
      doc.id,
      doc.data() as Map<String, dynamic>? ?? const {},
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'ingredientKey': ingredientKey,
      'name': name,
      'amountNote': amountNote,
      'isChecked': isChecked,
      if (sourceRecipeId != null) 'sourceRecipeId': sourceRecipeId,
      'createdAt': Timestamp.fromDate(createdAt ?? DateTime.now()),
    };
  }
}

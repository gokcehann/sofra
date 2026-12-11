import 'package:cloud_firestore/cloud_firestore.dart';

class DailyLog {
  const DailyLog({
    required this.id,
    required this.userId,
    required this.dateKey,
    required this.loggedAt,
    required this.mealType,
    required this.title,
    this.recipeId,
    this.imageUrl = '',
    this.isPantryMatched = false,
    this.servings = 1,
    required this.calories,
    required this.proteinG,
    required this.carbG,
    required this.fatG,
  });

  final String id;
  final String userId;

  /// ISO date key `yyyy-MM-dd` used for grouping daily & 7-day charts.
  final String dateKey;
  final DateTime loggedAt;

  /// 'KAHVALTI' | 'ÖĞLE' | 'ARA ÖĞÜN' | 'AKŞAM'
  final String mealType;
  final String title;
  final String? recipeId;
  final String imageUrl;
  final bool isPantryMatched;
  final int servings;
  final int calories;
  final int proteinG;
  final int carbG;
  final int fatG;

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  factory DailyLog.fromMap(String id, Map<String, dynamic> data) {
    final rawLoggedAt = data['loggedAt'];
    return DailyLog(
      id: id,
      userId: data['userId'] as String? ?? '',
      dateKey: data['dateKey'] as String? ?? formatDateKey(DateTime.now()),
      loggedAt: rawLoggedAt is Timestamp
          ? rawLoggedAt.toDate()
          : DateTime.now(),
      mealType: data['mealType'] as String? ?? 'ÖĞLE',
      title: data['title'] as String? ?? '',
      recipeId: data['recipeId'] as String?,
      imageUrl: data['imageUrl'] as String? ?? '',
      isPantryMatched: data['isPantryMatched'] as bool? ?? false,
      servings: (data['servings'] as num?)?.toInt() ?? 1,
      calories: (data['calories'] as num?)?.toInt() ?? 0,
      proteinG: (data['proteinG'] as num?)?.toInt() ?? 0,
      carbG: (data['carbG'] as num?)?.toInt() ?? 0,
      fatG: (data['fatG'] as num?)?.toInt() ?? 0,
    );
  }

  factory DailyLog.fromFirestore(DocumentSnapshot doc) {
    return DailyLog.fromMap(
      doc.id,
      doc.data() as Map<String, dynamic>? ?? const {},
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'dateKey': dateKey,
      'loggedAt': Timestamp.fromDate(loggedAt),
      'mealType': mealType,
      'title': title,
      if (recipeId != null) 'recipeId': recipeId,
      'imageUrl': imageUrl,
      'isPantryMatched': isPantryMatched,
      'servings': servings,
      'calories': calories,
      'proteinG': proteinG,
      'carbG': carbG,
      'fatG': fatG,
    };
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    this.allergens = const [],
    this.dailyCalorieGoal = 1900,
    this.proteinGoalG = 130,
    this.carbGoalG = 210,
    this.fatGoalG = 65,
    this.favoriteRecipeIds = const [],
  });

  final String uid;
  final String displayName;
  final String email;
  final List<String> allergens;
  final int dailyCalorieGoal;
  final int proteinGoalG;
  final int carbGoalG;
  final int fatGoalG;
  final List<String> favoriteRecipeIds;

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      displayName: data['displayName'] as String? ?? 'Mutfak Şefi',
      email: data['email'] as String? ?? '',
      allergens: List<String>.from(data['allergens'] as List? ?? const []),
      dailyCalorieGoal: (data['dailyCalorieGoal'] as num?)?.toInt() ?? 1900,
      proteinGoalG: (data['proteinGoalG'] as num?)?.toInt() ?? 130,
      carbGoalG: (data['carbGoalG'] as num?)?.toInt() ?? 210,
      fatGoalG: (data['fatGoalG'] as num?)?.toInt() ?? 65,
      favoriteRecipeIds: List<String>.from(
        data['favoriteRecipeIds'] as List? ?? const [],
      ),
    );
  }

  factory UserProfile.fromFirestore(DocumentSnapshot doc) {
    return UserProfile.fromMap(
      doc.id,
      doc.data() as Map<String, dynamic>? ?? const {},
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'displayName': displayName,
      'email': email,
      'allergens': allergens,
      'dailyCalorieGoal': dailyCalorieGoal,
      'proteinGoalG': proteinGoalG,
      'carbGoalG': carbGoalG,
      'fatGoalG': fatGoalG,
      'favoriteRecipeIds': favoriteRecipeIds,
    };
  }

  UserProfile copyWith({
    String? displayName,
    String? email,
    List<String>? allergens,
    int? dailyCalorieGoal,
    int? proteinGoalG,
    int? carbGoalG,
    int? fatGoalG,
    List<String>? favoriteRecipeIds,
  }) {
    return UserProfile(
      uid: uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      allergens: allergens ?? this.allergens,
      dailyCalorieGoal: dailyCalorieGoal ?? this.dailyCalorieGoal,
      proteinGoalG: proteinGoalG ?? this.proteinGoalG,
      carbGoalG: carbGoalG ?? this.carbGoalG,
      fatGoalG: fatGoalG ?? this.fatGoalG,
      favoriteRecipeIds: favoriteRecipeIds ?? this.favoriteRecipeIds,
    );
  }
}

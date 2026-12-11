import 'package:cloud_firestore/cloud_firestore.dart';

class RecipeIngredient {
  const RecipeIngredient({
    required this.ingredientKey,
    required this.name,
    required this.amount,
    required this.unit,
    this.prepNote = '',
    this.roleTag = '',
    this.isBasic = false,
  });

  final String ingredientKey;
  final String name;
  final double amount;
  final String unit;
  final String prepNote;
  final String roleTag;
  final bool isBasic;

  factory RecipeIngredient.fromMap(Map<String, dynamic> data) {
    return RecipeIngredient(
      ingredientKey: data['ingredientKey'] as String? ?? '',
      name: data['name'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 1,
      unit: data['unit'] as String? ?? '',
      prepNote: data['prepNote'] as String? ?? '',
      roleTag: data['roleTag'] as String? ?? '',
      isBasic: data['isBasic'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ingredientKey': ingredientKey,
      'name': name,
      'amount': amount,
      'unit': unit,
      'prepNote': prepNote,
      'roleTag': roleTag,
      'isBasic': isBasic,
    };
  }

  /// Formats scaled quantity cleanly (e.g., 1.5 -> "1,5", 300.0 -> "300").
  String formattedAmount(double scaleFactor) {
    final scaled = amount * scaleFactor;
    final rounded = (scaled * 10).round() / 10;
    final numStr = rounded == rounded.roundToDouble()
        ? rounded.round().toString()
        : rounded.toStringAsFixed(1).replaceAll('.', ',');
    return unit.isEmpty ? numStr : '$numStr $unit';
  }
}

class RecipeStep {
  const RecipeStep({
    required this.stepNumber,
    required this.title,
    required this.instruction,
    this.timerSeconds,
    this.heatBadge,
    this.chefTip,
    this.imageUrl,
  });

  final int stepNumber;
  final String title;
  final String instruction;
  final int? timerSeconds;
  final String? heatBadge;
  final String? chefTip;
  final String? imageUrl;

  factory RecipeStep.fromMap(Map<String, dynamic> data) {
    return RecipeStep(
      stepNumber: (data['stepNumber'] as num?)?.toInt() ?? 1,
      title: data['title'] as String? ?? '',
      instruction: data['instruction'] as String? ?? '',
      timerSeconds: (data['timerSeconds'] as num?)?.toInt(),
      heatBadge: data['heatBadge'] as String?,
      chefTip: data['chefTip'] as String?,
      imageUrl: data['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'stepNumber': stepNumber,
      'title': title,
      'instruction': instruction,
      if (timerSeconds != null) 'timerSeconds': timerSeconds,
      if (heatBadge != null) 'heatBadge': heatBadge,
      if (chefTip != null) 'chefTip': chefTip,
      if (imageUrl != null) 'imageUrl': imageUrl,
    };
  }
}

class Recipe {
  const Recipe({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.videoId,
    this.videoDuration = '08:30',
    this.rating = 4.8,
    this.ratingCount = '1.1k',
    required this.prepMinutes,
    required this.cookMinutes,
    this.baseServings = 2,
    required this.difficulty,
    required this.mealTypes,
    required this.equipment,
    required this.equipmentLabel,
    this.dietTags = const [],
    this.allergens = const [],
    this.quickTags = const [],
    required this.caloriesPerServing,
    required this.proteinG,
    required this.carbG,
    required this.fatG,
    required this.ingredients,
    required this.steps,
  });

  final String id;
  final String title;
  final String subtitle;
  final String imageUrl;

  /// Manually curated YouTube video ID stored in Firestore (no YouTube API quota).
  final String videoId;
  final String videoDuration;
  final double rating;
  final String ratingCount;
  final int prepMinutes;
  final int cookMinutes;
  final int baseServings;

  /// 'easy' | 'medium' | 'hard'
  final String difficulty;

  /// e.g. ['ogle', 'aksam']
  final List<String> mealTypes;

  /// e.g. ['tek_tava', 'firinsiz', 'minimum_bulasik', 'airfryer', 'duduklu']
  final List<String> equipment;
  final String equipmentLabel;

  /// e.g. ['bol_protein', 'vegan', 'vejetaryen', 'glutensiz', 'laktozsuz', 'ogrenci_dostu', 'dusuk_karb']
  final List<String> dietTags;

  /// e.g. ['gluten', 'laktoz', 'yumurta', 'fistik']
  final List<String> allergens;
  final List<String> quickTags;

  final int caloriesPerServing;
  final int proteinG;
  final int carbG;
  final int fatG;

  final List<RecipeIngredient> ingredients;
  final List<RecipeStep> steps;

  int get totalMinutes => prepMinutes + cookMinutes;

  factory Recipe.fromMap(String id, Map<String, dynamic> data) {
    return Recipe(
      id: id,
      title: data['title'] as String? ?? '',
      subtitle: data['subtitle'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      videoId: data['videoId'] as String? ?? '',
      videoDuration: data['videoDuration'] as String? ?? '08:30',
      rating: (data['rating'] as num?)?.toDouble() ?? 4.8,
      ratingCount: data['ratingCount'] as String? ?? '500+',
      prepMinutes: (data['prepMinutes'] as num?)?.toInt() ?? 10,
      cookMinutes: (data['cookMinutes'] as num?)?.toInt() ?? 15,
      baseServings: (data['baseServings'] as num?)?.toInt() ?? 2,
      difficulty: data['difficulty'] as String? ?? 'easy',
      mealTypes: List<String>.from(data['mealTypes'] as List? ?? const []),
      equipment: List<String>.from(data['equipment'] as List? ?? const []),
      equipmentLabel: data['equipmentLabel'] as String? ?? 'Tek Tava',
      dietTags: List<String>.from(data['dietTags'] as List? ?? const []),
      allergens: List<String>.from(data['allergens'] as List? ?? const []),
      quickTags: List<String>.from(data['quickTags'] as List? ?? const []),
      caloriesPerServing: (data['caloriesPerServing'] as num?)?.toInt() ?? 350,
      proteinG: (data['proteinG'] as num?)?.toInt() ?? 20,
      carbG: (data['carbG'] as num?)?.toInt() ?? 30,
      fatG: (data['fatG'] as num?)?.toInt() ?? 12,
      ingredients: (data['ingredients'] as List? ?? const [])
          .map((e) => RecipeIngredient.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      steps: (data['steps'] as List? ?? const [])
          .map((e) => RecipeStep.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  factory Recipe.fromFirestore(DocumentSnapshot doc) {
    return Recipe.fromMap(
      doc.id,
      doc.data() as Map<String, dynamic>? ?? const {},
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'subtitle': subtitle,
      'imageUrl': imageUrl,
      'videoId': videoId,
      'videoDuration': videoDuration,
      'rating': rating,
      'ratingCount': ratingCount,
      'prepMinutes': prepMinutes,
      'cookMinutes': cookMinutes,
      'baseServings': baseServings,
      'difficulty': difficulty,
      'mealTypes': mealTypes,
      'equipment': equipment,
      'equipmentLabel': equipmentLabel,
      'dietTags': dietTags,
      'allergens': allergens,
      'quickTags': quickTags,
      'caloriesPerServing': caloriesPerServing,
      'proteinG': proteinG,
      'carbG': carbG,
      'fatG': fatG,
      'ingredients': ingredients.map((e) => e.toMap()).toList(),
      'steps': steps.map((e) => e.toMap()).toList(),
    };
  }
}

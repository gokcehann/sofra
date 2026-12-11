import 'package:cloud_firestore/cloud_firestore.dart';

class SubstitutionRule {
  const SubstitutionRule({
    required this.id,
    required this.missingIngredientKey,
    required this.missingIngredientName,
    required this.title,
    required this.substituteIngredientKeys,
    required this.ratioInstruction,
    required this.benefitNote,
    required this.compatibilityPercent,
  });

  final String id;
  final String missingIngredientKey;
  final String missingIngredientName;
  final String title;

  /// Keys required in user's pantry for this substitution to be fully ready.
  final List<String> substituteIngredientKeys;
  final String ratioInstruction;
  final String benefitNote;
  final int compatibilityPercent;

  factory SubstitutionRule.fromMap(String id, Map<String, dynamic> data) {
    return SubstitutionRule(
      id: id,
      missingIngredientKey: data['missingIngredientKey'] as String? ?? '',
      missingIngredientName: data['missingIngredientName'] as String? ?? '',
      title: data['title'] as String? ?? '',
      substituteIngredientKeys: List<String>.from(
        data['substituteIngredientKeys'] as List? ?? const [],
      ),
      ratioInstruction: data['ratioInstruction'] as String? ?? '',
      benefitNote: data['benefitNote'] as String? ?? '',
      compatibilityPercent:
          (data['compatibilityPercent'] as num?)?.toInt() ?? 90,
    );
  }

  factory SubstitutionRule.fromFirestore(DocumentSnapshot doc) {
    return SubstitutionRule.fromMap(
      doc.id,
      doc.data() as Map<String, dynamic>? ?? const {},
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'missingIngredientKey': missingIngredientKey,
      'missingIngredientName': missingIngredientName,
      'title': title,
      'substituteIngredientKeys': substituteIngredientKeys,
      'ratioInstruction': ratioInstruction,
      'benefitNote': benefitNote,
      'compatibilityPercent': compatibilityPercent,
    };
  }
}

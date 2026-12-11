import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofra_mobil/data/models/recipe.dart';
import 'package:sofra_mobil/features/recipes/widgets/portion_scaler_slot.dart';

void main() {
  testWidgets('PortionScalerSlot increments and decrements servings',
      (WidgetTester tester) async {
    var servings = 2;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return PortionScalerSlot(
                baseServings: 2,
                currentServings: servings,
                onChanged: (next) => setState(() => servings = next),
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
  });

  test('RecipeIngredient.formattedAmount scales quantities cleanly', () {
    const ing = RecipeIngredient(
      ingredientKey: 'sut',
      name: 'Süt',
      amount: 1.5,
      unit: 'su bardağı',
    );
    expect(ing.formattedAmount(1.0), '1,5 su bardağı');
    expect(ing.formattedAmount(2.0), '3 su bardağı');
  });
}

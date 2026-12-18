import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/nutrition/domain/entities/nutrition_info.dart';
import 'package:slera/features/nutrition/presentation/widgets/nutrition_facts_card.dart';
import 'package:slera/l10n/app_localizations.dart';

void main() {
  group('NutritionFactsCard Widget', () {
    const testNutrition = NutritionInfo(
      calories: 520.0,
      protein: 28.0,
      carbohydrates: 60.0,
      fat: 16.0,
      saturatedFat: 3.5,
      fiber: 7.0,
      sugar: 6.0,
      sodium: 350.0,
      nutriScore: 'a',
      basis: 'per_serving',
      source: 'ai_estimate',
      confidence: 'medium',
    );

    testWidgets('renders calories, tabular figures, macros, and provenance metadata', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: NutritionFactsCard(nutrition: testNutrition, servings: 2),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('520'), findsOneWidget);
      expect(find.text('kcal'), findsOneWidget);
      expect(find.text('28.0g'), findsOneWidget);
      expect(find.text('60.0g'), findsOneWidget);
      expect(find.text('16.0g'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('AI'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);

      final calorieText = tester.widget<Text>(find.text('520'));
      expect(
        calorieText.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      final proteinText = tester.widget<Text>(find.text('28.0g'));
      expect(
        proteinText.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });
  });
}

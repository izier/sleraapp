import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/cooking/presentation/widgets/deduction_review_sheet.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';

void main() {
  final now = DateTime(2026, 9, 17);
  final testRecipe = Recipe(
    id: 'recipe_nasi_goreng',
    title: 'Nasi Goreng Spesial',
    description: 'Classic Indonesian fried rice',
    authorId: 'user_1',
    servings: 2,
    createdAt: now,
    originalLanguage: 'id',
    sourceType: 'manual',
    ingredients: const [
      Ingredient(
        id: 'ing_egg',
        name: 'Telur Ayam',
        displayName: '2 butir Telur Ayam',
        quantity: 2,
        unit: 'butir',
      ),
      Ingredient(
        id: 'ing_garlic',
        name: 'Bawang Putih',
        displayName: '3 siung Bawang Putih',
        quantity: 3,
        unit: 'siung',
      ),
    ],
    steps: const [
      Step(
        index: 0,
        instruction: 'Tumis bawang putih dan ceplok telur.',
      ),
    ],
  );

  Widget createTestWidget({
    required void Function(DeductionReviewResult?) onResult,
  }) {
    return MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('id'),
      home: Scaffold(
        body: Builder(
          builder: (context) {
            return Center(
              child: ElevatedButton(
                onPressed: () async {
                  final result = await DeductionReviewSheet.show(
                    context,
                    testRecipe,
                    {'ing_egg', 'ing_garlic'},
                    {'ing_egg': 2.0, 'ing_garlic': 3.0},
                  );
                  onResult(result);
                },
                child: const Text('Open Sheet'),
              ),
            );
          },
        ),
      ),
    );
  }

  testWidgets('DeductionReviewSheet displays items with default Masih Ada status and returns calibration on confirm', (tester) async {
    DeductionReviewResult? capturedResult;

    await tester.pumpWidget(
      createTestWidget(
        onResult: (result) => capturedResult = result,
      ),
    );

    // Open sheet
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    // Verify ingredients and depletion statuses are visible
    expect(find.text('Telur Ayam'), findsOneWidget);
    expect(find.text('Bawang Putih'), findsOneWidget);
    expect(find.text('Masih Ada'), findsNWidgets(2));
    expect(find.text('Tinggal Dikit'), findsNWidgets(2));
    expect(find.text('Habis'), findsNWidgets(2));

    // For egg: tap "Tinggal Dikit" (first instance)
    await tester.tap(find.text('Tinggal Dikit').first);
    await tester.pumpAndSettle();

    // For garlic: tap "Habis" (second instance)
    await tester.tap(find.text('Habis').last);
    await tester.pumpAndSettle();

    // Confirm
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();

    expect(capturedResult, isNotNull);
    expect(capturedResult!.depletionStates['ing_egg'], DepletionState.low);
    expect(capturedResult!.depletionStates['ing_garlic'], DepletionState.empty);
    expect(capturedResult!.lowStockIngredientIds, {'ing_egg'});
    expect(capturedResult!.depletedIngredientIds, {'ing_garlic'});
    expect(capturedResult!.adjustments['ing_egg'], 2.0);
    expect(capturedResult!.adjustments['ing_garlic'], 3.0);
  });

  testWidgets('DeductionReviewSheet returns empty result on Lewati (skip)', (tester) async {
    DeductionReviewResult? capturedResult;

    await tester.pumpWidget(
      createTestWidget(
        onResult: (result) => capturedResult = result,
      ),
    );

    // Open sheet
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    // Tap Skip (first SleraButton)
    await tester.tap(find.byType(SleraButton).first);
    await tester.pumpAndSettle();

    expect(capturedResult, isNotNull);
    expect(capturedResult!.adjustments, isEmpty);
    expect(capturedResult!.depletionStates, isEmpty);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/plates/presentation/widgets/slera_cook_card_canvas.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_cost_provider.dart';
import 'package:slera/l10n/app_localizations.dart';

void main() {
  Widget wrapCard(Widget child, {bool dark = false}) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: (dark ? appDarkTheme : appLightTheme).copyWith(
        extensions: [dark ? AppThemeExtension.dark : AppThemeExtension.light],
      ),
      home: Scaffold(
        body: Center(
          child: FittedBox(fit: BoxFit.contain, child: child),
        ),
      ),
    );
  }

  group('SleraCookCardCanvas Widget Tests', () {
    testWidgets(
      'renders 9:16 layout with cook time, cost/serving vs takeout, rescued chips, rating, tweakNote, and slera.app badge',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          wrapCard(
            SleraCookCardCanvas(
              personalization: UserPersonalization.empty().copyWith(
                region: 'USA',
                currency: 'USD',
              ),
              data: const SleraCookCardData(
                title: 'Crispy Skin Salmon Bowl',
                cookTimeLabel: '25 min',
                homeCostPerServing: 6.0,
                estimatedSavingsVsTakeout: 24.0,
                currency: 'USD',
                rescuedIngredients: ['Baby Spinach', 'Lemon'],
                rating: 5.0,
                tweakNote: 'Seared 1 extra minute per side',
                authorName: 'Chef Ana',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final canvasSize = tester.getSize(find.byType(SleraCookCardCanvas));
        expect(canvasSize.width / canvasSize.height, closeTo(9 / 16, 0.01));

        expect(find.text('Crispy Skin Salmon Bowl'), findsOneWidget);
        expect(find.text('25 min'), findsOneWidget);
        expect(find.text('\$6.00/serving'), findsOneWidget);
        expect(find.text('Est. \$24.00 saved vs. takeout'), findsOneWidget);
        expect(find.text('Rescued from pantry'), findsOneWidget);
        expect(find.text('Baby Spinach'), findsOneWidget);
        expect(find.text('Lemon'), findsOneWidget);
        expect(find.text('5.0'), findsOneWidget);
        expect(
          find.text('Tweak: Seared 1 extra minute per side'),
          findsOneWidget,
        );
        expect(find.text('slera.app'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets(
      'cleanly omits cost, takeout savings, rescued chips, rating, and tweakNote when unavailable',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          wrapCard(
            const SleraCookCardCanvas(
              data: SleraCookCardData(
                title: 'Simple Tomato Toast',
                cookTimeLabel: '5 min',
              ),
            ),
            dark: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Simple Tomato Toast'), findsOneWidget);
        expect(find.text('5 min'), findsOneWidget);
        expect(find.textContaining('/serving'), findsNothing);
        expect(find.textContaining('saved vs. takeout'), findsNothing);
        expect(find.text('Rescued from pantry'), findsNothing);
        expect(find.textContaining('Tweak:'), findsNothing);
        expect(find.text('slera.app'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets(
      'buildInMemoryCookCardData derives cook time, savings, and rescued ingredients in-memory',
      (tester) async {
        late AppLocalizations t;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) {
                t = AppLocalizations.of(context)!;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        final recipe = Recipe(
          id: 'rec-1',
          title: 'Garlic Fried Rice',
          description: 'Quick pantry meal',
          ingredients: const [
            Ingredient(
              id: 'i1',
              name: 'Garlic',
              displayName: 'Garlic',
              quantity: 3,
              unit: 'cloves',
              ingredientId: 'garlic',
            ),
          ],
          steps: const [
            Step(
              index: 0,
              instruction: 'Stir fry',
              timers: [600],
            ),
          ],
          authorId: 'u1',
          createdAt: DateTime(2027, 2, 1),
          servings: 2,
          sourceType: 'original',
          originalLanguage: 'en',
        );

        final data = buildInMemoryCookCardData(
          t: t,
          fallbackTitle: 'Garlic Fried Rice',
          recipe: recipe,
          recipeCost: const RecipeCostState(
            totalCost: 8.0,
            currency: 'USD',
            priceCount: 1,
          ),
          pantryLines: [
            PantryLine(
              id: 'p1',
              householdId: 'h1',
              ingredientId: 'garlic',
              displayName: 'Garlic',
              quantityValue: 4,
              quantityUnit: 'cloves',
              unitFamily: UnitFamily.count,
              quantityConfidence: 0.9,
              identityConfidence: 1.0,
              lastEventAt: DateTime(2027, 2, 1),
              lastUpdatedAt: DateTime(2027, 2, 1),
              category: 'Produce',
              storageType: 'Dry',
              shelfLifeDays: 14,
              expirationExpected: DateTime.now().add(const Duration(days: 1)),
            ),
          ],
          personalization: UserPersonalization.empty().copyWith(
            region: 'USA',
            currency: 'USD',
          ),
          rating: 4.5,
          tweakNote: 'Added chili crisp',
        );

        expect(data.title, equals('Garlic Fried Rice'));
        expect(data.cookTimeLabel, equals('10 min'));
        expect(data.homeCostPerServing, equals(4.0));
        expect(data.estimatedSavingsVsTakeout, equals(28.0)); // (18*2) - 8
        expect(data.rescuedIngredients, equals(['Garlic']));
        expect(data.tweakNote, equals('Added chili crisp'));
      },
    );
  });
}

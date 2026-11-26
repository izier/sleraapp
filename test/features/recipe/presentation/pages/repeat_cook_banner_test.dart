import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/features/plates/domain/entities/plate_post.dart';
import 'package:slera/features/plates/presentation/providers/plate_providers.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/features/recipe/presentation/pages/recipe_detail_page.dart';
import 'package:slera/l10n/app_localizations.dart';

void main() {
  final sampleRecipe = Recipe(
    id: 'rec_repeat_1',
    title: 'Crispy Chicken Katsudon',
    description: 'Comfort bowl',
    ingredients: const [
      Ingredient(
        id: 'i1',
        name: 'chicken cutlet',
        displayName: 'chicken cutlet',
        quantity: 1,
        unit: 'piece',
      ),
    ],
    steps: const [
      recipe_step.Step(index: 0, instruction: 'Simmer dashi and egg.'),
    ],
    authorId: 'u_author',
    createdAt: DateTime.utc(2026, 11, 1),
    servings: 2,
    sourceType: 'user',
    originalLanguage: 'en',
  );

  Widget wrapWithPlates(List<PlatePost> plates) {
    return ProviderScope(
      overrides: [
        userRecipePlatesProvider(sampleRecipe.id).overrideWith(
          (ref) => Stream.value(plates),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('id')],
        home: Scaffold(body: RepeatCookBanner(recipe: sampleRecipe)),
      ),
    );
  }

  group('RepeatCookBanner', () {
    testWidgets('renders cook count, latest tweak note, and rating when user cooked recipe', (
      tester,
    ) async {
      final plates = [
        PlatePost(
          id: 'p_latest',
          userId: 'u1',
          authorName: 'Chef Test',
          recipeId: sampleRecipe.id,
          caption: 'Best batch yet',
          tweakNote: 'Extra mirin and 30s shorter simmer',
          rating: 5.0,
          createdAt: DateTime.utc(2026, 11, 20),
        ),
        PlatePost(
          id: 'p_first',
          userId: 'u1',
          authorName: 'Chef Test',
          recipeId: sampleRecipe.id,
          caption: 'First attempt',
          tweakNote: 'Too salty',
          rating: 3.5,
          createdAt: DateTime.utc(2026, 11, 5),
        ),
      ];

      await tester.pumpWidget(wrapWithPlates(plates));
      await tester.pumpAndSettle();

      expect(find.text('You cooked this 2 times'), findsOneWidget);
      expect(
        find.text('Last tweak note: Extra mirin and 30s shorter simmer'),
        findsOneWidget,
      );
      expect(find.text('Your rating: 5/5'), findsOneWidget);
      expect(find.text('Log Cook'), findsOneWidget);
    });

    testWidgets('stays hidden when user has not cooked the recipe yet', (
      tester,
    ) async {
      await tester.pumpWidget(wrapWithPlates(const []));
      await tester.pumpAndSettle();

      expect(find.text('Log Cook'), findsNothing);
      expect(find.textContaining('You cooked this'), findsNothing);
    });
  });
}

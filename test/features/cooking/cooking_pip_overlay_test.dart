// ignore_for_file: subtype_of_sealed_class

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/features/cooking/presentation/providers/cooking_provider.dart';
import 'package:slera/features/cooking/presentation/widgets/cooking_pip_overlay.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/l10n/app_localizations.dart';

class _FakeCookingNotifier extends StateNotifier<CookingState>
    with Fake
    implements CookingNotifier {
  _FakeCookingNotifier(super.initialState);
}

void main() {
  testWidgets(
    'CookingPipOverlay renders above Navigator without an Overlay ancestor',
    (tester) async {
      final recipe = Recipe(
        id: 'recipe-pip-1',
        title: '#834 Oreo Goreng',
        description: 'Crispy fried snack',
        ingredients: const [
          Ingredient(
            id: 'ing-1',
            name: 'oreo',
            displayName: 'Oreo',
            quantity: 4,
            unit: 'pcs',
            ingredientId: 'oreo',
          ),
        ],
        steps: const [
          recipe_step.Step(
            index: 0,
            instruction: 'Dip in batter and fry',
            timers: [1800],
          ),
        ],
        authorId: 'user-1',
        createdAt: DateTime(2026, 1, 1),
        servings: 1,
        sourceType: 'manual',
        originalLanguage: 'en',
        visibility: 'public',
      );

      final initialState = CookingState(
        activeRecipeId: recipe.id,
        sessions: {
          recipe.id: RecipeCookingState(
            recipe: recipe,
            currentStepIndex: 0,
            timers: const [
              StepTimer(id: 'timer-1', duration: 1800, remaining: 1800),
            ],
            updatedAt: DateTime(2026, 1, 1),
          ),
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cookingProvider.overrideWith(
              (ref) => _FakeCookingNotifier(initialState),
            ),
            cookingPipVisibleProvider.overrideWith((ref) => true),
            isCookingPageActiveProvider.overrideWith((ref) => false),
          ],
          child: MaterialApp(
            theme: appLightTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            // Mount in builder Stack exactly like SleraApp (above Navigator/Overlay)
            builder: (context, child) {
              return Stack(
                children: [
                  child ?? const SizedBox(),
                  const CookingPipOverlay(),
                ],
              );
            },
            home: const Scaffold(body: SizedBox.shrink()),
          ),
        ),
      );

      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('#834 Oreo Goreng'), findsOneWidget);
      expect(find.text('30:00'), findsOneWidget);
    },
  );
}

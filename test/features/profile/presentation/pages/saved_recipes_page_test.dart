import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/features/home/presentation/providers/home_filter_provider.dart';
import 'package:slera/features/lists/domain/entities/slera_list.dart';
import 'package:slera/features/lists/presentation/providers/lists_provider.dart';
import 'package:slera/features/plates/presentation/providers/plate_providers.dart';
import 'package:slera/features/profile/presentation/pages/saved_recipes_page.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/social/presentation/providers/cooking_plans_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/buttons/slera_icon_button.dart';

void main() {
  Recipe sampleRecipe(String id, String title) => Recipe(
    id: id,
    title: title,
    description: 'Simple test recipe',
    ingredients: const [],
    steps: const [],
    authorId: 'u1',
    createdAt: DateTime.utc(2026, 11, 27),
    servings: 2,
    sourceType: 'user',
    originalLanguage: 'en',
  );

  Widget buildApp(
    AsyncValue<List<Recipe>> libraryState, {
    List<Recipe> savedList = const [],
  }) {
    return ProviderScope(
      overrides: [
        homeSavedAndImportedRecipesProvider.overrideWithValue(libraryState),
        savedRecipesProvider.overrideWith((ref) => Stream.value(savedList)),
        savedPostsProvider.overrideWith((ref) => const []),
        userListsProvider.overrideWith((ref) => Stream.value(const <SleraList>[])),
      ],
      child: MaterialApp(
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SavedRecipesPage(),
      ),
    );
  }

  final exportButtonFinder = find.byWidgetPredicate(
    (w) => w is SleraIconButton && w.appIcon == AppIcons.share,
  );

  group('SavedRecipesPage Export & Physics Tests', () {
    testWidgets('Export icon is disabled during AsyncLoading and does not emit false empty-library toast', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp(const AsyncLoading<List<Recipe>>()));
      await tester.pump();

      final exportButton = tester.widget<SleraIconButton>(exportButtonFinder);
      expect(exportButton.onPressed, isNull);

      await tester.tap(exportButtonFinder, warnIfMissed: false);
      await tester.pump();
      expect(
        find.text('Add or save at least one recipe before exporting.'),
        findsNothing,
      );
    });

    testWidgets('Export icon enables once hydrated and opens export sheet, while _SavedRecipesList uses BouncingScrollPhysics', (
      tester,
    ) async {
      final recipe = sampleRecipe('r1', 'Garlic Wings');
      await tester.pumpWidget(
        buildApp(
          AsyncData<List<Recipe>>([recipe]),
          savedList: [recipe],
        ),
      );
      await tester.pumpAndSettle();

      // Verify _SavedRecipesList ListView uses BouncingScrollPhysics
      final listView = tester.widget<ListView>(find.byType(ListView));
      expect(listView.physics, isA<BouncingScrollPhysics>());

      final exportButton = tester.widget<SleraIconButton>(exportButtonFinder);
      expect(exportButton.onPressed, isNotNull);

      await tester.tap(exportButtonFinder);
      await tester.pumpAndSettle();

      expect(find.text('1-Tap Recipe Backup & Export (0 Sparks)'), findsOneWidget);
      expect(find.text('Export JSON'), findsOneWidget);
      expect(find.text('Export Markdown'), findsOneWidget);
    });

    testWidgets('Export sheet shows error toast instead of empty-library message when library provider errors', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildApp(AsyncError<List<Recipe>>(Exception('boom'), StackTrace.empty)),
      );
      await tester.pumpAndSettle();

      await tester.tap(exportButtonFinder);
      await tester.pump();

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(
        find.text('Add or save at least one recipe before exporting.'),
        findsNothing,
      );
    });
  });
}

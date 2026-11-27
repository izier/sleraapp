import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/lists/domain/entities/slera_list.dart';
import 'package:slera/features/lists/presentation/providers/lists_provider.dart';
import 'package:slera/features/profile/presentation/widgets/profile_collection_highlights.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/media/recipe_image.dart';

void main() {
  testWidgets(
    'ProfileCollectionHighlights uses RecipeImage instead of raw CachedNetworkImage for cover URLs',
    (tester) async {
      final collection = SleraList(
        id: 'list_1',
        userId: 'u1',
        title: 'Quick Weeknight',
        visibility: 'public',
        coverImageUrl: 'https://img-global.cpcdn.com/recipes/123/photo.jpg',
        createdAt: DateTime.utc(2026, 11, 27),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userListsProvider.overrideWith((ref) => Stream.value([collection])),
          ],
          child: MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: ProfileCollectionHighlights(userId: 'u1', isSelf: true),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(RecipeImage), findsOneWidget);
      final recipeImage = tester.widget<RecipeImage>(find.byType(RecipeImage));
      expect(recipeImage.usePlatformViewOnWeb, isTrue);
      expect(
        recipeImage.url,
        'https://img-global.cpcdn.com/recipes/123/photo.jpg',
      );
      // On VM test (kIsWeb == false), RecipeImage delegates internally, whereas raw CachedNetworkImage is not directly built by ProfileCollectionHighlights
      expect(
        find.descendant(
          of: find.byType(ProfileCollectionHighlights),
          matching: find.byWidgetPredicate(
            (w) =>
                w is CachedNetworkImage &&
                w.memCacheWidth == 160 &&
                w.memCacheHeight == 160,
          ),
        ),
        findsNothing,
      );
    },
  );
}

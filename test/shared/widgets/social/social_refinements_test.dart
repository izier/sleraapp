import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/home/presentation/widgets/recipe_card.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/plates/domain/entities/plate_post.dart';
import 'package:slera/features/plates/presentation/providers/plate_providers.dart';
import 'package:slera/features/plates/presentation/widgets/plate_feed_card.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/features/recipe/domain/services/recipe_pantry_matcher.dart';
import 'package:slera/features/recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import 'package:slera/features/social/presentation/providers/repost_provider.dart';
import 'package:slera/features/social/presentation/providers/social_actions_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/ai/ai_providers.dart';
import 'package:slera/services/ai/recipe_translation_service.dart';
import 'package:slera/shared/widgets/layout/slera_grouped_section.dart';
import 'package:slera/shared/widgets/social/social_action_bar.dart';
import 'package:slera/shared/widgets/social/threaded_comments_sheet.dart';
import 'package:slera/shared/widgets/text/translatable_text_block.dart';

class _TestAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    with Fake
    implements AuthNotifier {
  _TestAuthNotifier([AppUser? user]) : super(AsyncValue.data(user));
}

class _FakeRepostController with Fake implements RepostController {
  final List<String> toggledTargetIds = [];

  @override
  Future<bool> toggleRepost({
    required String targetId,
    required String targetType,
    required String targetTitle,
    String? targetImageUrl,
    String? originalAuthorId,
    String? originalAuthorName,
  }) async {
    toggledTargetIds.add(targetId);
    return false;
  }
}

class _EmptyPersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty();
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _MockHttpOverrides();
  });

  group('TranslatableTextBlock', () {
    testWidgets(
      'truncates long text with Show more and translates inline on tap with caching',
      (tester) async {
        var calls = 0;
        final service = RecipeTranslationService(
          translateText: (text, {required String to}) async {
            calls++;
            return 'Resep ini sangat renyah dengan bawang putih gurih. ${'Baris tambahan. ' * 8}';
          },
        );

        final longEnglishText =
            'This crispy garlic chicken stays crunchy for hours when double fried '
            'and tossed with aromatic roasted garlic chili oil at the end of cooking. ' *
            4;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              recipeTranslationServiceProvider.overrideWithValue(service),
            ],
            child: MaterialApp(
              locale: const Locale('id'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en'), Locale('id')],
              theme: appLightTheme.copyWith(
                extensions: [AppThemeExtension.light],
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: SizedBox(
                    width: 300,
                    child: TranslatableTextBlock(
                      text: longEnglishText,
                      maxLines: 3,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Selengkapnya'), findsOneWidget);
        expect(find.text('Lihat terjemahan'), findsOneWidget);

        await tester.ensureVisible(find.text('Selengkapnya'));
        await tester.tap(find.text('Selengkapnya'));
        await tester.pumpAndSettle();
        expect(find.text('Lebih sedikit'), findsOneWidget);

        await tester.ensureVisible(find.text('Lihat terjemahan'));
        await tester.tap(find.text('Lihat terjemahan'));
        await tester.pumpAndSettle();
        expect(calls, 1);
        expect(find.textContaining('Resep ini sangat renyah'), findsOneWidget);
        expect(find.text('Lihat asli'), findsOneWidget);

        await tester.ensureVisible(find.text('Lihat asli'));
        await tester.tap(find.text('Lihat asli'));
        await tester.pumpAndSettle();
        expect(find.textContaining('This crispy garlic chicken'), findsOneWidget);

        // Switching back uses in-memory cache (still 1 service call).
        await tester.ensureVisible(find.text('Lihat terjemahan'));
        await tester.tap(find.text('Lihat terjemahan'));
        await tester.pumpAndSettle();
        expect(calls, 1);
      },
    );

    testWidgets('hides translation link when comment already matches UI locale', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('id')],
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: TranslatableTextBlock(
                text: 'This crispy garlic recipe is delicious and very fast to cook.',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('See translation'), findsNothing);
    });
  });

  group('RecipeCard expanded social feed layout', () {
    testWidgets(
      'renders author header, multi-image carousel counter, Like, Comment, Repost, and Save actions',
      (tester) async {
        final recipe = Recipe(
          id: 'rec_social_1',
          title: 'Crispy Garlic Chicken Wings',
          description: 'Golden wings tossed in garlic glaze.',
          ingredients: const [
            Ingredient(
              id: 'i1',
              name: 'chicken wings',
              displayName: '500g chicken wings',
              quantity: 500,
              unit: 'g',
            ),
          ],
          steps: const [
            recipe_step.Step(
              index: 0,
              instruction: 'Fry wings until golden.',
              timers: [600],
            ),
          ],
          authorId: 'user_chef_1',
          authorName: 'Chef Maya',
          createdAt: DateTime(2026, 11, 20),
          servings: 2,
          sourceType: 'manual',
          originalLanguage: 'en',
          mainImageUrl: 'https://example.com/wings1.jpg',
          imageUrls: const [
            'https://example.com/wings1.jpg',
            'https://example.com/wings2.jpg',
          ],
          likesCount: 14,
          commentsCount: 5,
          repostsCount: 3,
          ratingAverage: 4.9,
          ratingCount: 8,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((ref) => _TestAuthNotifier()),
              pantryMatchIndexProvider.overrideWithValue(
                PantryMatchIndex.fromPantry(const []),
              ),
              personalizationProvider.overrideWith(
                () => _EmptyPersonalizationNotifier(),
              ),
              userProfileProvider(recipe.authorId).overrideWith(
                (ref) async => const UserProfile(
                  id: 'user_chef_1',
                  username: 'chefmaya',
                  displayName: 'Chef Maya',
                  subscriptionTier: SubscriptionTier.plus,
                ),
              ),
              userSavedRecipeIdsProvider.overrideWith(
                (ref) => Stream.value(const <String>{}),
              ),
              isItemRepostedProvider(
                recipe.id,
              ).overrideWith((ref) => Stream.value(false)),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en'), Locale('id')],
              theme: appLightTheme.copyWith(
                extensions: [AppThemeExtension.light],
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: RecipeCard(recipe: recipe, expanded: true),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Chef Maya'), findsOneWidget);
        expect(find.text('1/2'), findsOneWidget);
        expect(find.text('14'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('Crispy Garlic Chicken Wings'), findsOneWidget);
        expect(find.text('Source linked'), findsNothing);
        expect(find.text('Imported source'), findsNothing);
        expect(find.text('Missing 1'), findsOneWidget);
      },
    );

    testWidgets(
      'renders structured preview card when recipe has no media and suppresses source/missing clutter',
      (tester) async {
        final noMediaRecipe = Recipe(
          id: 'rec_nomedia_1',
          title: 'Smash Burger Base',
          description: 'Crispy lacy edge beef patty with toasted brioche.',
          ingredients: const [
            Ingredient(
              id: 'i1',
              name: 'ground beef',
              displayName: '300g ground beef',
              quantity: 300,
              unit: 'g',
            ),
            Ingredient(
              id: 'i2',
              name: 'brioche bun',
              displayName: '2 brioche buns',
              quantity: 2,
              unit: 'pcs',
            ),
            Ingredient(
              id: 'i3',
              name: 'cheddar',
              displayName: '2 slices cheddar',
              quantity: 2,
              unit: 'slice',
            ),
            Ingredient(
              id: 'i4',
              name: 'onion',
              displayName: '1 onion',
              quantity: 1,
              unit: 'pcs',
            ),
          ],
          steps: const [
            recipe_step.Step(
              index: 0,
              instruction: 'Smash beef onto hot skillet.',
              timers: [300],
            ),
          ],
          authorId: 'user_chef_1',
          authorName: 'Chef Maya',
          createdAt: DateTime(2026, 11, 20),
          servings: 2,
          sourceType: 'imported',
          sourceUrl: 'https://example.com/burger',
          originalLanguage: 'en',
          likesCount: 9,
          commentsCount: 2,
          repostsCount: 1,
          ratingAverage: 4.7,
          ratingCount: 4,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((ref) => _TestAuthNotifier()),
              pantryMatchIndexProvider.overrideWithValue(
                PantryMatchIndex.fromPantry(const []),
              ),
              personalizationProvider.overrideWith(
                () => _EmptyPersonalizationNotifier(),
              ),
              userProfileProvider(noMediaRecipe.authorId).overrideWith(
                (ref) async => const UserProfile(
                  id: 'user_chef_1',
                  username: 'chefmaya',
                  displayName: 'Chef Maya',
                ),
              ),
              userSavedRecipeIdsProvider.overrideWith(
                (ref) => Stream.value(const <String>{}),
              ),
              isItemRepostedProvider(
                noMediaRecipe.id,
              ).overrideWith((ref) => Stream.value(false)),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en')],
              theme: appLightTheme.copyWith(
                extensions: [AppThemeExtension.light],
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: RecipeCard(recipe: noMediaRecipe, expanded: true),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Recipe'), findsOneWidget);
        expect(find.text('Smash Burger Base'), findsOneWidget);
        expect(find.text('4 ingredients'), findsOneWidget);
        expect(
          find.text('ground beef · brioche bun · cheddar · onion'),
          findsOneWidget,
        );
        expect(find.text('Missing 4'), findsNothing);
        expect(find.text('Source linked'), findsNothing);
        expect(find.text('Imported source'), findsNothing);
      },
    );
  });

  group('ThreadedCommentsSheet recipe attachments', () {
    testWidgets('renders attached recipe card inside comment thread', (
      tester,
    ) async {
      final commentWithRecipe = RecipeComment(
        id: 'c_att_1',
        userId: 'u_helper',
        username: 'burgerking',
        displayName: 'Chef Alex',
        text: 'Try this smash burger recipe!',
        createdAt: DateTime(2026, 11, 24),
        attachedRecipeId: 'rec_burger_1',
        attachedRecipeTitle: 'Lacy Smash Burger',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => _TestAuthNotifier()),
            blockedUsersProvider.overrideWith((ref) => Stream.value(const {})),
            userProfileProvider('u_helper').overrideWith(
              (ref) async => const UserProfile(
                id: 'u_helper',
                username: 'burgerking',
                displayName: 'Chef Alex',
              ),
            ),
            threadCommentsProvider((
              collectionName: 'posts',
              docId: 'post_1',
            )).overrideWith((ref) => Stream.value([commentWithRecipe])),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en')],
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: ThreadedCommentsSheet(
                targetId: 'post_1',
                collectionName: 'posts',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Try this smash burger recipe!'), findsOneWidget);
      expect(find.text('Lacy Smash Burger'), findsOneWidget);
    });
  });

  group('Social counts, unrepost GoRouter safety, and card parity', () {
    test(
      'resolveDisplayedSocialCount keeps active items at least 1 even when serverCount is 0',
      () {
        expect(
          resolveDisplayedSocialCount(
            serverCount: 0,
            delta: 0,
            isActive: true,
          ),
          1,
        );
        expect(
          resolveDisplayedSocialCount(
            serverCount: 0,
            delta: -1,
            isActive: false,
          ),
          0,
        );
        expect(
          resolveDisplayedSocialCount(
            serverCount: 2,
            delta: 0,
            isActive: true,
          ),
          2,
        );
        expect(
          resolveDisplayedSocialCount(
            serverCount: 1,
            delta: 1,
            isActive: true,
          ),
          2,
        );
      },
    );

    testWidgets(
      'unreposting via RecipeCard action sheet inside GoRouter shows 1, offers Remove Repost, and pops cleanly',
      (tester) async {
        final fakeRepost = _FakeRepostController();
        const signedInUser = AppUser(
          id: 'viewer_1',
          email: 'viewer@slera.app',
          displayName: 'Viewer Chef',
          username: 'viewerchef',
        );
        final recipe = Recipe(
          id: 'rec_unrepost_1',
          title: 'Crispy Tempeh Tacos',
          description: 'Crunchy spiced tempeh with lime crema.',
          ingredients: const [],
          steps: const [],
          authorId: 'chef_2',
          authorName: 'Chef Sari',
          createdAt: DateTime(2026, 11, 20),
          servings: 2,
          sourceType: 'manual',
          originalLanguage: 'en',
          likesCount: 5,
          commentsCount: 2,
          repostsCount: 0,
        );

        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: SingleChildScrollView(
                  child: RecipeCard(recipe: recipe, expanded: true),
                ),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith(
                (ref) => _TestAuthNotifier(signedInUser),
              ),
              repostControllerProvider.overrideWithValue(fakeRepost),
              pantryMatchIndexProvider.overrideWithValue(
                PantryMatchIndex.fromPantry(const []),
              ),
              personalizationProvider.overrideWith(
                () => _EmptyPersonalizationNotifier(),
              ),
              userProfileProvider(recipe.authorId).overrideWith(
                (ref) async => const UserProfile(
                  id: 'chef_2',
                  username: 'chefsari',
                  displayName: 'Chef Sari',
                ),
              ),
              userSavedRecipeIdsProvider.overrideWith(
                (ref) => Stream.value(const <String>{'rec_unrepost_1'}),
              ),
              isItemRepostedProvider(
                recipe.id,
              ).overrideWith((ref) => Stream.value(true)),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              locale: const Locale('en'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en')],
              theme: appLightTheme.copyWith(
                extensions: [AppThemeExtension.light],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Active repost on a recipe with server repostsCount == 0 renders '1'.
        final repostIconFinder = find.byWidgetPredicate(
          (w) => w is AppIcon && w.svgAssetPath == SleraIcons.repostFill,
        );
        expect(repostIconFinder, findsOneWidget);
        expect(find.text('1'), findsOneWidget);

        await tester.tap(repostIconFinder);
        await tester.pumpAndSettle();

        expect(find.byType(SleraListTile), findsAtLeast(2));
        expect(find.text('Remove Repost'), findsOneWidget);

        await tester.tap(find.text('Remove Repost'));
        await tester.pumpAndSettle();

        expect(fakeRepost.toggledTargetIds, ['rec_unrepost_1']);
        expect(tester.takeException(), isNull);
        expect(find.text('Crispy Tempeh Tacos'), findsOneWidget);

        // Overflow menu uses horizontal dots and shows 'Remove from Saved'.
        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is AppIcon && w.iconPair == AppIcons.more,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Remove from Saved'), findsOneWidget);
      },
    );

    testWidgets(
      'RecipeCard and PlateFeedCard use matching SocialActionBar icon sizes and horizontal more buttons',
      (tester) async {
        final recipe = Recipe(
          id: 'rec_parity_1',
          title: 'Parity Soto',
          description: 'Broth.',
          ingredients: const [],
          steps: const [],
          authorId: 'chef_p',
          authorName: 'Chef P',
          createdAt: DateTime(2026, 11, 20),
          servings: 2,
          sourceType: 'manual',
          originalLanguage: 'en',
        );
        final post = PlatePost(
          id: 'post_parity_1',
          userId: 'chef_p',
          caption: 'Post parity test',
          visibility: 'public',
          createdAt: DateTime(2026, 11, 20),
          authorName: 'Chef P',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((ref) => _TestAuthNotifier()),
              pantryMatchIndexProvider.overrideWithValue(
                PantryMatchIndex.fromPantry(const []),
              ),
              personalizationProvider.overrideWith(
                () => _EmptyPersonalizationNotifier(),
              ),
              userProfileProvider('chef_p').overrideWith(
                (ref) async => const UserProfile(
                  id: 'chef_p',
                  username: 'chefp',
                  displayName: 'Chef P',
                ),
              ),
              userSavedRecipeIdsProvider.overrideWith(
                (ref) => Stream.value(const <String>{}),
              ),
              userSavedPostIdsProvider.overrideWith(
                (ref) => Stream.value(const <String>{}),
              ),
              plateLikedByMeProvider(
                post.id,
              ).overrideWith((ref) => Stream.value(false)),
              isItemRepostedProvider(
                recipe.id,
              ).overrideWith((ref) => Stream.value(false)),
              isItemRepostedProvider(
                post.id,
              ).overrideWith((ref) => Stream.value(false)),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en')],
              theme: appLightTheme.copyWith(
                extensions: [AppThemeExtension.light],
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      RecipeCard(recipe: recipe, expanded: true),
                      PlateFeedCard(plate: post),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SocialActionBar), findsNWidgets(2));
        expect(
          find.byWidgetPredicate(
            (w) => w is AppIcon && w.iconPair == AppIcons.more,
          ),
          findsNWidgets(2),
        );
        final socialBarIcons = tester.widgetList<AppIcon>(
          find.descendant(
            of: find.byType(SocialActionBar),
            matching: find.byType(AppIcon),
          ),
        );
        for (final icon in socialBarIcons) {
          expect(icon.size, AppIconSize.control);
        }
      },
    );
  });
}

class _MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _MockHttpClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName;
    if (name == #getUrl ||
        name == #get ||
        name == #open ||
        name == #openUrl) {
      return Future.value(_MockHttpClientRequest());
    }
    return null;
  }
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #close) {
      return Future.value(_MockHttpClientResponse());
    }
    if (invocation.memberName == #headers) {
      return _MockHttpHeaders();
    }
    return null;
  }
}

class _MockHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  static const List<int> _transparentPng = [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ];

  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => _transparentPng.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_transparentPng]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

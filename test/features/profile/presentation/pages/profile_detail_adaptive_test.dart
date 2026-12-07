import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/home/presentation/widgets/recipe_card.dart';
import 'package:slera/features/lists/presentation/providers/lists_provider.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_economy_provider.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/plates/domain/entities/plate_post.dart';
import 'package:slera/features/plates/presentation/providers/plate_providers.dart';
import 'package:slera/features/plates/presentation/widgets/plate_feed_card.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:slera/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:slera/features/profile/presentation/pages/profile_page.dart';
import 'package:slera/features/profile/presentation/pages/social_user_list_page.dart';
import 'package:slera/features/profile/presentation/pages/user_profile_detail_page.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';
import 'package:slera/features/profile/presentation/widgets/profile_collection_highlights.dart';
import 'package:slera/features/profile/presentation/widgets/profile_header.dart';
import 'package:slera/features/profile/presentation/widgets/profile_plates_tab.dart';
import 'package:slera/features/profile/presentation/widgets/profile_reposts_tab.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/services/recipe_pantry_matcher.dart';
import 'package:slera/features/recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_provider.dart';
import 'package:slera/features/social/domain/entities/slera_repost.dart';
import 'package:slera/features/social/presentation/providers/repost_provider.dart';
import 'package:slera/features/social/presentation/providers/social_actions_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/providers/app_settings_provider.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/inputs/app_search_bar.dart';
import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:slera/shared/widgets/media/user_avatar.dart';

class _MockAppSettingsNotifier extends AppSettingsNotifier {
  @override
  AppSettingsState build() {
    return const AppSettingsState(
      themeMode: ThemeMode.light,
      locale: Locale('en'),
      voiceGuideEnabled: true,
      voiceAutoReadNextStep: true,
      voiceConfirmActions: true,
      voiceTimerAnnouncements: true,
      voiceLanguageCode: 'en',
      voiceSpeechRate: 1.0,
      notifyRecommendations: true,
      notifyPantryExpiry: true,
      notifySocial: true,
      notifyCookingTimers: true,
    );
  }
}

class _MockAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _MockAuthNotifier(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockPersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty();
}

void main() {
  const sampleUser = AppUser(
    id: 'user-1',
    email: 'chef@slera.app',
    displayName: 'Chef Mario',
    username: 'chefmario',
    subscriptionTier: SubscriptionTier.pro,
    bio: 'Passionate Italian chef in Jakarta',
    location: 'Jakarta, Indonesia',
    website: 'https://slera.app',
  );

  const otherProfile = UserProfile(
    id: 'chef-2',
    displayName: 'Chef Nadine',
    username: 'chefnadine',
    subscriptionTier: SubscriptionTier.pro,
    bio: 'Pastry & sourdough specialist',
    location: 'Bandung, Indonesia',
    website: 'https://nadinebakes.example',
  );

  List<Recipe> buildRecipes(String authorId) => [
    for (var i = 1; i <= 4; i++)
      Recipe(
        id: 'rec-$authorId-$i',
        title: 'Signature Dish $i',
        description: 'Delicious homemade dish number $i',
        ingredients: const [],
        steps: const [],
        authorId: authorId,
        createdAt: DateTime(2026, 1, i),
        servings: 2,
        sourceType: 'original',
        originalLanguage: 'en',
        tags: const ['Quick', 'Dinner'],
      ),
  ];

  List<PlatePost> buildPlates(String userId, String authorName) => [
    for (var i = 1; i <= 4; i++)
      PlatePost(
        id: 'plate-$userId-$i',
        userId: userId,
        authorName: authorName,
        caption: 'Cooked plate number $i tonight!',
        rating: 5.0,
        likeCount: 10 + i,
        commentsCount: 2,
        repostsCount: 1,
        createdAt: DateTime(2026, 2, i),
      ),
  ];

  List<SleraRepost> buildReposts(String userId, String displayName) => [
    for (var i = 1; i <= 3; i++)
      SleraRepost(
        id: 'repost-$userId-$i',
        userId: userId,
        userDisplayName: displayName,
        targetId: 'target-$i',
        targetType: 'recipe',
        targetTitle: 'Reposted Recipe $i',
        originalAuthorName: 'Chef Original $i',
        repostedAt: DateTime(2026, 3, i),
      ),
  ];

  Widget buildApp({
    required Widget home,
    required AppUser? currentUser,
    required String targetUserId,
    required String targetDisplayName,
    List<Recipe>? recipes,
    List<PlatePost>? plates,
    List<SleraRepost>? reposts,
  }) {
    final effectiveRecipes = recipes ?? buildRecipes(targetUserId);
    final effectivePlates =
        plates ?? buildPlates(targetUserId, targetDisplayName);
    final effectiveReposts =
        reposts ?? buildReposts(targetUserId, targetDisplayName);

    return ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => _MockAppSettingsNotifier()),
        authStateProvider.overrideWith(
          (ref) => _MockAuthNotifier(AsyncValue.data(currentUser)),
        ),
        personalizationProvider.overrideWith(_MockPersonalizationNotifier.new),
        pantryEconomyProvider.overrideWithValue(
          HouseholdPantryEconomy.empty(currency: 'USD'),
        ),
        pantryMatchIndexProvider.overrideWithValue(
          PantryMatchIndex.fromPantry(const []),
        ),
        userRecipesProvider(
          targetUserId,
        ).overrideWith((ref) => Stream.value(effectiveRecipes)),
        userPlatesProvider((
          userId: targetUserId,
          includePrivate: currentUser?.id == targetUserId,
        )).overrideWith((ref) => Stream.value(effectivePlates)),
        userListsProvider.overrideWith((ref) => Stream.value(const [])),
        userPublicCollectionsProvider(
          targetUserId,
        ).overrideWith((ref) => Stream.value(const [])),
        userRepostsProvider(
          targetUserId,
        ).overrideWith((ref) => Stream.value(effectiveReposts)),
        userStatsProvider(
          targetUserId,
        ).overrideWithValue(const AsyncData((followers: 128, following: 42))),
        userProfileProvider(
          targetUserId,
        ).overrideWith((ref) async => otherProfile),
        isFollowingProvider((
          followerId: currentUser?.id ?? '',
          followingId: targetUserId,
        )).overrideWith((ref) => Stream.value(false)),
        blockedUsersProvider.overrideWith((ref) => Stream.value(const {})),
        userSavedRecipeIdsProvider.overrideWith(
          (ref) => Stream.value(const <String>{}),
        ),
        userSavedPostIdsProvider.overrideWith(
          (ref) => Stream.value(const <String>{}),
        ),
        recipeSocialOverridesProvider.overrideWith(
          RecipeSocialOverridesNotifier.new,
        ),
        plateSocialOverridesProvider.overrideWith(
          PlateSocialOverridesNotifier.new,
        ),
        isItemRepostedProvider.overrideWith((ref, id) => Stream.value(false)),
        plateLikedByMeProvider.overrideWith((ref, id) => Stream.value(false)),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        home: home,
      ),
    );
  }

  group('profile detail adaptive helpers', () {
    test('keep compact widths fluid', () {
      expect(profileUsesBoundedContentForWidth(319), isFalse);
      expect(editProfileUsesBoundedContentForWidth(599), isFalse);
      expect(socialUserListUsesBoundedContentForWidth(599), isFalse);
      expect(userProfileDetailUsesBoundedContentForWidth(599), isFalse);
    });

    test('bound content from medium widths upward', () {
      expect(profileUsesBoundedContentForWidth(600), isTrue);
      expect(editProfileUsesBoundedContentForWidth(840), isTrue);
      expect(socialUserListUsesBoundedContentForWidth(1200), isTrue);
      expect(userProfileDetailUsesBoundedContentForWidth(1200), isTrue);
    });
  });

  group('Profile Desktop Header & Grids (R3)', () {
    for (final size in [const Size(840, 900), const Size(1440, 900)]) {
      testWidgets(
        'ProfilePage renders 935px Instagram-Web header, 480px search, and 3-column Recipes & Plates grids at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            buildApp(
              home: const ProfilePage(),
              currentUser: sampleUser,
              targetUserId: sampleUser.id,
              targetDisplayName: sampleUser.displayName,
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(SliverAppBar), findsNothing);
          expect(find.byType(ProfileHeader), findsOneWidget);

          final headerSize = tester.getSize(find.byType(ProfileHeader));
          expect(
            headerSize.width,
            lessThanOrEqualTo(SleraBreakpoints.profileMaxWidth),
          );

          // Avatar on the left of display name
          final avatarRect = tester.getRect(
            find.descendant(
              of: find.byType(ProfileHeader),
              matching: find.byType(UserAvatar),
            ),
          );
          final nameRect = tester.getRect(find.text('Chef Mario'));
          expect(avatarRect.right, lessThan(nameRect.left));
          expect(avatarRect.width, greaterThanOrEqualTo(112.0));

          // Compact intrinsic-width inline action buttons
          final editButtonSize = tester.getSize(
            find.ancestor(
              of: find.text('Edit profile'),
              matching: find.byType(SleraButton),
            ).first,
          );
          expect(editButtonSize.width, lessThan(220.0));
          expect(find.byTooltip('Saved'), findsOneWidget);
          expect(find.byTooltip('Share Profile'), findsOneWidget);
          expect(find.byTooltip('Settings'), findsOneWidget);

          // Inline stats
          expect(find.text('128'), findsOneWidget);
          expect(find.text('42'), findsOneWidget);

          // Search bar capped at <= 480px
          final searchWidth = tester.getSize(find.byType(AppSearchBar)).width;
          expect(searchWidth, lessThanOrEqualTo(480.0));

          // Recipes tab: 3-column grid of RecipeCard(gridLayout: true)
          final recipeCards = find.byType(RecipeCard);
          expect(recipeCards, findsNWidgets(4));
          for (var i = 0; i < 4; i++) {
            expect(
              tester.widget<RecipeCard>(recipeCards.at(i)).gridLayout,
              isTrue,
            );
          }
          final r0 = tester.getRect(recipeCards.at(0));
          final r1 = tester.getRect(recipeCards.at(1));
          final r2 = tester.getRect(recipeCards.at(2));
          final r3 = tester.getRect(recipeCards.at(3));
          expect(r0.top, closeTo(r1.top, 0.5));
          expect(r1.top, closeTo(r2.top, 0.5));
          expect(r3.top, greaterThan(r0.bottom - 1.0));

          // Switch to Plates tab -> 3-column grid of PlateFeedCard(compact: true)
          await tester.tap(find.text('Posts'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(ProfilePlatesTab), findsOneWidget);

          final plateCards = find.byType(PlateFeedCard);
          expect(plateCards, findsNWidgets(4));
          for (var i = 0; i < 4; i++) {
            expect(
              tester.widget<PlateFeedCard>(plateCards.at(i)).compact,
              isTrue,
            );
          }
          final p0 = tester.getRect(plateCards.at(0));
          final p1 = tester.getRect(plateCards.at(1));
          final p2 = tester.getRect(plateCards.at(2));
          final p3 = tester.getRect(plateCards.at(3));
          expect(p0.top, closeTo(p1.top, 0.5));
          expect(p1.top, closeTo(p2.top, 0.5));
          expect(p3.top, greaterThan(p0.bottom - 1.0));

          // Switch to Reposts tab -> capped search & 2-column grid
          await tester.tap(find.text('Reposts'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(ProfileRepostsTab), findsOneWidget);
          final repostSearchWidth = tester
              .getSize(
                find.descendant(
                  of: find.byType(ProfileRepostsTab),
                  matching: find.byType(AppSearchBar),
                ),
              )
              .width;
          expect(repostSearchWidth, lessThanOrEqualTo(480.0));
          final rep0 = tester.getRect(find.text('Reposted Recipe 1'));
          final rep1 = tester.getRect(find.text('Reposted Recipe 2'));
          expect(rep0.top, closeTo(rep1.top, 0.5));
        },
      );
    }

    testWidgets(
      'UserProfileDetailPage renders 935px Instagram-Web header & inline Follow/Chat/Share/More at 1440x900',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildApp(
            home: UserProfileDetailPage(
              userId: otherProfile.id,
              profile: otherProfile,
            ),
            currentUser: sampleUser,
            targetUserId: otherProfile.id,
            targetDisplayName: otherProfile.displayName,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(SliverAppBar), findsNothing);

        final nameRect = tester.getRect(find.text('Chef Nadine').first);
        final avatarRect = tester.getRect(
          find.byType(UserAvatar).first,
        );
        expect(avatarRect.right, lessThan(nameRect.left));
        expect(avatarRect.width, greaterThanOrEqualTo(112.0));

        // Compact intrinsic-width Follow + Chat + Share + More buttons
        final followButtonSize = tester.getSize(
          find.ancestor(
            of: find.text('Follow'),
            matching: find.byType(SleraButton),
          ).first,
        );
        expect(followButtonSize.width, lessThan(200.0));
        expect(find.text('Chat'), findsOneWidget);
        expect(find.byTooltip('Share Profile'), findsOneWidget);
        expect(find.byTooltip('Menu'), findsAtLeastNWidgets(1));
        expect(
          tester.getRect(find.byTooltip('Menu').first).top,
          lessThan(avatarRect.bottom),
        );

        // 3-column Recipes grid
        final recipeCards = find.byType(RecipeCard);
        expect(recipeCards, findsNWidgets(4));
        expect(tester.widget<RecipeCard>(recipeCards.first).gridLayout, isTrue);
      },
    );

    testWidgets(
      'ProfilePage guest state removes SliverAppBar and centers inside 935px on desktop',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildApp(
            home: const ProfilePage(),
            currentUser: null,
            targetUserId: 'guest',
            targetDisplayName: 'Guest',
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(SliverAppBar), findsNothing);
        expect(find.text('Your Cooking Profile'), findsOneWidget);
        expect(find.text('Sign In / Create Account'), findsOneWidget);
      },
    );

    testWidgets(
      'Preserves mobile/tablet (< 840px) SliverAppBar and 1-column grids at 390x844 and 768x1024',
      (tester) async {
        for (final size in [const Size(390, 844), const Size(768, 1024)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            buildApp(
              home: const ProfilePage(),
              currentUser: sampleUser,
              targetUserId: sampleUser.id,
              targetDisplayName: sampleUser.displayName,
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(SliverAppBar), findsOneWidget);

          await tester.drag(
            find.byType(NestedScrollView),
            const Offset(0, -320),
          );
          await tester.pumpAndSettle();

          final recipeCards = find.byType(RecipeCard);
          expect(recipeCards, findsAtLeastNWidgets(2));
          expect(
            tester.widget<RecipeCard>(recipeCards.at(0)).gridLayout,
            isFalse,
          );
          final r0 = tester.getRect(recipeCards.at(0));
          final r1 = tester.getRect(recipeCards.at(1));
          expect(r1.top, greaterThan(r0.bottom - 1.0));
        }
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );
  });
}

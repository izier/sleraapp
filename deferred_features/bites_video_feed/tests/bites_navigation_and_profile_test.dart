import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/router/route_names.dart';
import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/home/presentation/widgets/home_dashboard_widgets.dart';
import 'package:slera/features/lists/presentation/providers/lists_provider.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';
import 'package:slera/features/profile/presentation/widgets/profile_saved_recipes_tab.dart';
import 'package:slera/features/profile/presentation/widgets/profile_user_bites_tab.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/search/presentation/pages/search_page.dart';
import 'package:slera/features/social/presentation/providers/cooking_plans_provider.dart';
import 'package:slera/features/social/presentation/providers/video_post_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/feature_flags/feature_flag_service.dart';
import 'package:slera/shared/widgets/inputs/app_search_bar.dart';

class _MockAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _MockAuthNotifier(AppUser? user) : super(AsyncValue.data(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockPersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty();
}

class _MockHttpClient implements HttpClient {
  const _MockHttpClient();
  @override
  dynamic noSuchMethod(Invocation invocation) {
    final memberName = invocation.memberName;
    if (memberName == #getUrl ||
        memberName == #get ||
        memberName == #open ||
        memberName == #openUrl) {
      return Future<HttpClientRequest>.value(_MockHttpClientRequest());
    }
    return null;
  }
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #close) {
      return Future<HttpClientResponse>.value(const _MockHttpClientResponse());
    }
    if (invocation.memberName == #headers) {
      return _MockHttpHeaders();
    }
    return null;
  }
}

class _MockHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpClientResponse implements HttpClientResponse {
  const _MockHttpClientResponse();
  @override
  int get statusCode => 404;
  @override
  int get contentLength => 0;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  dynamic noSuchMethod(Invocation invocation) => const Stream<List<int>>.empty();
}

class _MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      const _MockHttpClient();
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _MockHttpOverrides();
  });

  Widget buildRoutedApp({
    required Widget home,
    required List<dynamic> overrides,
    required void Function(Object? extra) onVideoFeedOpened,
  }) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(body: home),
        ),
        GoRoute(
          path: RouteNames.videoFeed,
          builder: (_, state) {
            onVideoFeedOpened(state.extra);
            return const Scaffold(body: Text('VideoFeedStub'));
          },
        ),
      ],
    );

    return ProviderScope(
      overrides: overrides.cast(),
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
      ),
    );
  }

  testWidgets(
    'FoodReelsCarouselWidget handles empty thumbnail and passes biteId on tap',
    (tester) async {
      Object? capturedExtra;
      final reel = VideoPost(
        id: 'bite_home_1',
        creatorId: 'creator_1',
        creatorName: 'Chef Anna',
        creatorAvatar: '',
        videoUrl: 'https://example.com/v1.mp4',
        caption: 'Crispy Tofu Bowl',
        category: 'quick_meals',
        thumbnail: '',
      );

      await tester.pumpWidget(
        buildRoutedApp(
          home: const SingleChildScrollView(child: FoodReelsCarouselWidget()),
          overrides: [
            videoPostsProvider.overrideWith((ref) => Stream.value([reel])),
            isFeatureGloballyEnabledProvider(
              AppFeature.bitesVideoFeed,
            ).overrideWithValue(true),
          ],
          onVideoFeedOpened: (extra) => capturedExtra = extra,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('@Chef Anna'), findsOneWidget);
      await tester.tap(find.text('@Chef Anna'));
      await tester.pumpAndSettle();

      expect(find.text('VideoFeedStub'), findsOneWidget);
      expect(capturedExtra, {'biteId': 'bite_home_1', 'initialIndex': 0});
    },
  );

  testWidgets(
    'UserBitesListTab passes biteId and creatorId when BiteCard is tapped',
    (tester) async {
      Object? capturedExtra;
      const owner = AppUser(
        id: 'owner_1',
        email: 'owner@slera.app',
        username: 'chef_owner',
        displayName: 'Chef Owner',
      );
      final pendingBite = VideoPost(
        id: 'bite_pending_1',
        creatorId: 'owner_1',
        creatorName: 'Chef Owner',
        creatorAvatar: '',
        title: 'PendingGarlicNoodles',
        videoUrl: 'https://example.com/pending.mp4',
        caption: 'Quick garlic noodles',
        category: 'cooking_hacks',
        thumbnail: '',
        status: 'pending_review',
      );

      await tester.pumpWidget(
        buildRoutedApp(
          home: const UserBitesListTab(userId: 'owner_1'),
          overrides: [
            authStateProvider.overrideWith((ref) => _MockAuthNotifier(owner)),
            userBitesProvider('owner_1').overrideWith(
              (ref) => Stream.value([pendingBite]),
            ),
          ],
          onVideoFeedOpened: (extra) => capturedExtra = extra,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PendingGarlicNoodles'), findsOneWidget);
      await tester.tap(find.text('PendingGarlicNoodles'));
      await tester.pumpAndSettle();

      expect(find.text('VideoFeedStub'), findsOneWidget);
      expect(capturedExtra, {
        'biteId': 'bite_pending_1',
        'creatorId': 'owner_1',
      });
    },
  );

  testWidgets(
    'SavedRecipeListTab Bites subtab filters results and passes biteId on tap',
    (tester) async {
      Object? capturedExtra;
      final bites = [
        VideoPost(
          id: 'saved_bite_1',
          creatorId: 'c1',
          creatorName: 'Chef One',
          creatorAvatar: '',
          title: 'Spicy Ramen',
          videoUrl: 'https://example.com/1.mp4',
          caption: 'Broth in 10 minutes',
          category: 'quick_meals',
          thumbnail: '',
        ),
        VideoPost(
          id: 'saved_bite_2',
          creatorId: 'c2',
          creatorName: 'Chef Two',
          creatorAvatar: '',
          title: 'Matcha Cheesecake',
          videoUrl: 'https://example.com/2.mp4',
          caption: 'No bake dessert',
          category: 'baking',
          thumbnail: '',
        ),
      ];

      await tester.pumpWidget(
        buildRoutedApp(
          home: const SavedRecipeListTab(),
          overrides: [
            isFeatureGloballyEnabledProvider(
              AppFeature.bitesVideoFeed,
            ).overrideWithValue(true),
            savedBitesProvider.overrideWith((ref) => Stream.value(bites)),
            savedRecipesProvider.overrideWith(
              (ref) => Stream.value(const <Recipe>[]),
            ),
            userListsProvider.overrideWith((ref) => Stream.value(const [])),
          ],
          onVideoFeedOpened: (extra) => capturedExtra = extra,
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Bites subtab
      await tester.tap(find.text('Bites'));
      await tester.pumpAndSettle();

      expect(find.text('Spicy Ramen'), findsOneWidget);
      expect(find.text('Matcha Cheesecake'), findsOneWidget);

      // Search for "Ramen" and confirm Matcha Cheesecake is filtered out
      await tester.enterText(find.byType(AppSearchBar), 'Ramen');
      await tester.pumpAndSettle();

      expect(find.text('Spicy Ramen'), findsOneWidget);
      expect(find.text('Matcha Cheesecake'), findsNothing);

      await tester.tap(find.text('Spicy Ramen'));
      await tester.pumpAndSettle();

      expect(capturedExtra, {'biteId': 'saved_bite_1'});
    },
  );

  testWidgets(
    'SearchPage Bites tab searches title/recipeTitle and passes biteId on tap',
    (tester) async {
      Object? capturedExtra;
      const user = AppUser(
        id: 'user_1',
        email: 'user@slera.app',
        username: 'chef_slera',
        displayName: 'Chef Slera',
      );
      final bites = [
        VideoPost(
          id: 'search_bite_1',
          creatorId: 'c1',
          creatorName: 'Chef One',
          creatorAvatar: '',
          title: 'Crispy Rendang Bites',
          videoUrl: 'https://example.com/1.mp4',
          caption: 'Weekend special',
          category: 'street_food',
          recipeId: 'rec_1',
          recipeTitle: 'Beef Rendang',
          thumbnail: '',
        ),
        VideoPost(
          id: 'search_bite_2',
          creatorId: 'c2',
          creatorName: 'Chef Two',
          creatorAvatar: '',
          title: 'Cold Brew Tonic',
          videoUrl: 'https://example.com/2.mp4',
          caption: 'Morning coffee',
          category: 'other',
          thumbnail: '',
        ),
      ];

      await tester.pumpWidget(
        buildRoutedApp(
          home: const SearchPage(),
          overrides: [
            isFeatureGloballyEnabledProvider(
              AppFeature.bitesVideoFeed,
            ).overrideWithValue(true),
            authStateProvider.overrideWith((ref) => _MockAuthNotifier(user)),
            pantryLinesProvider.overrideWith((ref) => Stream.value(const [])),
            videoPostsProvider.overrideWith((ref) => Stream.value(bites)),
            userProfilesProvider.overrideWith((ref) => const <UserProfile>[]),
            personalizationProvider.overrideWith(
              () => _MockPersonalizationNotifier(),
            ),
          ],
          onVideoFeedOpened: (extra) => capturedExtra = extra,
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Bites tab
      await tester.tap(find.text('Bites'));
      await tester.pumpAndSettle();

      expect(find.text('Crispy Rendang Bites'), findsOneWidget);
      expect(find.text('Cold Brew Tonic'), findsOneWidget);

      // Search by recipeTitle ("Rendang")
      await tester.enterText(find.byType(TextField).first, 'Rendang');
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.text('Crispy Rendang Bites'), findsOneWidget);
      expect(find.text('Cold Brew Tonic'), findsNothing);

      final targetTile = find.text('Crispy Rendang Bites');
      await tester.ensureVisible(targetTile);
      await tester.pumpAndSettle();
      await tester.tap(targetTile);
      await tester.pumpAndSettle();

      expect(capturedExtra, {'biteId': 'search_bite_1', 'initialIndex': 0});
    },
  );
}

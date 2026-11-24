import 'dart:io';
import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/features/home/presentation/widgets/home_dashboard_widgets.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_list_provider.dart';
import 'package:slera/features/social/presentation/providers/social_actions_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/feature_flags/feature_flag_service.dart';
import 'package:slera/shared/widgets/ads/slera_banner_ad.dart';
import 'package:slera/shared/widgets/ads/slera_native_ad_card.dart';

class _FakePersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty();
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _MockHttpOverrides();
  });

  testWidgets('KitchenGlanceWidget renders segmented tabs', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pantryLinesProvider.overrideWith((ref) => Stream.value([])),
          shoppingListProvider.overrideWith((ref) => Stream.value([])),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: Scaffold(
            body: SingleChildScrollView(child: KitchenGlanceWidget()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kitchen Glance'), findsOneWidget);
    expect(find.text('In Stock'), findsOneWidget);
    expect(find.text('To Buy'), findsOneWidget);
  });

  test('nativeFeedAdInsertAfterRecipeIndices follows non-disruptive cadence', () {
    expect(nativeFeedAdInsertAfterRecipeIndices(0), isEmpty);
    expect(nativeFeedAdInsertAfterRecipeIndices(2), isEmpty);
    expect(nativeFeedAdInsertAfterRecipeIndices(3), isEmpty);
    expect(nativeFeedAdInsertAfterRecipeIndices(4), [2]);
    expect(nativeFeedAdInsertAfterRecipeIndices(9), [2, 8]);
    expect(nativeFeedAdInsertAfterRecipeIndices(20), [2, 8, 14]);
  });

  testWidgets(
    'ShortRecipeRecommendationWidget keeps <4 recipe feeds ad-free and inserts SleraNativeAdCard after 3rd recipe on 4+ recipes when ads enabled',
    (tester) async {
      List<Recipe> makeRecipes(int count) {
        return List<Recipe>.generate(
          count,
          (i) => Recipe(
            id: 'r${i + 1}',
            title: 'Recipe ${i + 1}',
            description: 'Home cooked dish ${i + 1}',
            ingredients: const [],
            steps: const [],
            authorId: 'chef_1',
            createdAt: DateTime(2026, 1, i + 1),
            servings: 2,
            sourceType: 'manual',
            originalLanguage: 'en',
          ),
        );
      }
      const authorProfiles = {
        'chef_1': UserProfile(
          id: 'chef_1',
          username: 'chef1',
          displayName: 'Chef One',
        ),
      };

      Future<void> pumpFeed({
        required List<Recipe> recipes,
        required bool adsEnabled,
        required bool sliver,
      }) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              isFeatureEnabledProvider(
                AppFeature.ads,
              ).overrideWithValue(adsEnabled),
              pantryLinesProvider.overrideWith((ref) => Stream.value(const [])),
              personalizationProvider.overrideWith(
                _FakePersonalizationNotifier.new,
              ),
              userSavedRecipeIdsProvider.overrideWith(
                (ref) => Stream.value(const <String>{}),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en')],
              home: Scaffold(
                body: sliver
                    ? CustomScrollView(
                        slivers: [
                          SliverShortRecipeRecommendationWidget(
                            recipes: recipes,
                            authorProfiles: authorProfiles,
                          ),
                        ],
                      )
                    : SingleChildScrollView(
                        child: ShortRecipeRecommendationWidget(
                          recipes: recipes,
                          authorProfiles: authorProfiles,
                        ),
                      ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      // Fewer than 4 recipes: zero above-the-fold native or banner ads
      final shortList = makeRecipes(2);
      await pumpFeed(recipes: shortList, adsEnabled: true, sliver: false);
      expect(find.text('Kecap Bango Chicken Wings'), findsNothing);
      expect(find.text('SPONSORED'), findsNothing);
      expect(find.byType(SleraBannerAd), findsNothing);
      expect(find.byType(SleraNativeAdCard), findsNothing);

      // 5 recipes: 1 native ad inserted after 3rd recipe when Free ads enabled
      final fullList = makeRecipes(5);
      await pumpFeed(recipes: fullList, adsEnabled: true, sliver: false);
      expect(find.byType(SleraBannerAd), findsNothing);
      expect(find.byType(SleraNativeAdCard), findsOneWidget);

      await pumpFeed(recipes: fullList, adsEnabled: false, sliver: false);
      expect(find.byType(SleraNativeAdCard), findsNothing);

      // Verify Sliver feed cadence matches (scroll down slightly since expanded social cards are tall)
      final fourList = makeRecipes(4);
      await pumpFeed(recipes: fourList, adsEnabled: true, sliver: true);
      await tester.scrollUntilVisible(
        find.byType(SleraNativeAdCard),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(SleraBannerAd), findsNothing);
      expect(find.byType(SleraNativeAdCard), findsOneWidget);

      await pumpFeed(recipes: fourList, adsEnabled: false, sliver: true);
      expect(find.byType(SleraNativeAdCard), findsNothing);
    },
  );
}

// ───────── HTTP OVERRIDES MOCK ─────────

class _MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _MockHttpClient();
  }
}

class _MockHttpClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    final memberName = invocation.memberName;
    if (memberName == #getUrl ||
        memberName == #get ||
        memberName == #open ||
        memberName == #openUrl) {
      return Future.value(_MockHttpClientRequest());
    }
    return null;
  }
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    final memberName = invocation.memberName;
    if (memberName == #close) {
      return Future.value(_MockHttpClientResponse());
    }
    if (memberName == #headers) {
      return _MockHttpHeaders();
    }
    return null;
  }
}

class _MockHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  final List<int> _transparentImage = [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
    0x00,
    0x00,
    0x00,
    0x0D,
    0x49,
    0x48,
    0x44,
    0x52,
    0x00,
    0x00,
    0x00,
    0x01,
    0x00,
    0x00,
    0x00,
    0x01,
    0x08,
    0x06,
    0x00,
    0x00,
    0x00,
    0x1F,
    0x15,
    0xC4,
    0x89,
    0x00,
    0x00,
    0x00,
    0x0A,
    0x49,
    0x44,
    0x41,
    0x54,
    0x78,
    0x9C,
    0x63,
    0x00,
    0x01,
    0x00,
    0x00,
    0x05,
    0x00,
    0x01,
    0x0D,
    0x0A,
    0x2D,
    0xB4,
    0x00,
    0x00,
    0x00,
    0x00,
    0x49,
    0x45,
    0x4E,
    0x44,
    0xAE,
    0x42,
    0x60,
    0x82,
  ];

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_transparentImage).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #statusCode) return 200;
    if (invocation.memberName == #reasonPhrase) return 'OK';
    if (invocation.memberName == #contentLength) {
      return _transparentImage.length;
    }
    if (invocation.memberName == #compressionState) {
      return HttpClientResponseCompressionState.notCompressed;
    }
    if (invocation.memberName == #headers) return _MockHttpHeaders();
    return null;
  }
}

class _MockHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

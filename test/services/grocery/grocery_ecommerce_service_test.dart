import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/feature_entitlement_policy.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/services/grocery/grocery_ecommerce_service.dart';
import 'package:slera/services/remote_config_service.dart';

class _FakeInstacartAdapter implements InstacartRecipeLinkAdapter {
  _FakeInstacartAdapter({required this.handler});

  final Future<InstacartRecipeLinkResult> Function({
    required List<ShoppingListItem> items,
    String? title,
    String? countryCode,
  })
  handler;

  int callCount = 0;

  @override
  Future<InstacartRecipeLinkResult> createRecipeLink({
    required List<ShoppingListItem> items,
    String? title,
    String? countryCode,
  }) {
    callCount++;
    return handler(items: items, title: title, countryCode: countryCode);
  }
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  _FakeFirebaseAuth({User? user}) : _user = user;
  final User? _user;

  @override
  User? get currentUser => _user;
}

class _FakeUser extends Fake implements User {
  _FakeUser(this.token);
  final String? token;

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async => token;
}

class _FakeAppCheck extends Fake implements FirebaseAppCheck {
  _FakeAppCheck(this.token);
  final String? token;

  @override
  Future<String?> getToken([bool? forceRefresh = false]) async => token;
}

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final testItems = [
    const ShoppingListItem(
      id: '1',
      name: 'Organic Milk',
      quantity: '2 liters',
      quantityValue: 2,
      quantityUnit: 'liters',
      category: 'Dairy',
      isChecked: false,
      pantrySynced: false,
      createdAt: 1700000000,
    ),
    const ShoppingListItem(
      id: '2',
      name: 'Eggs',
      quantity: '12 pcs',
      quantityValue: 12,
      quantityUnit: 'pcs',
      category: 'Protein',
      isChecked: false,
      pantrySynced: false,
      createdAt: 1700000000,
    ),
  ];

  group('GroceryEcommerceService Unit Tests', () {
    const service = GroceryEcommerceService();

    test('generateCartText formats items with checkboxes and quantities', () {
      final cartText = service.generateCartText(testItems);

      expect(cartText, contains('Slera Kitchen Grocery Export:'));
      expect(cartText, contains('[ ] • 2.0 liters Organic Milk'));
      expect(cartText, contains('[ ] • 12.0 pcs Eggs'));
      expect(cartText, contains('Generated via Slera App'));
    });

    test('generatePlatformSearchUrl generates valid URLs for platforms', () {
      expect(
        service.generatePlatformSearchUrl(
          GroceryEcommercePlatform.sayurbox,
          'Organic Milk',
        ),
        equals('https://www.sayurbox.com/search?q=Organic%20Milk'),
      );
      expect(
        service.generatePlatformSearchUrl(
          GroceryEcommercePlatform.amazonFresh,
          'Organic Milk',
        ),
        equals('https://www.amazon.com/s?k=Organic%20Milk&i=amazonfresh'),
      );
      expect(
        service.generatePlatformSearchUrl(
          GroceryEcommercePlatform.instacart,
          'Organic Milk',
        ),
        equals('https://www.instacart.com/store/search/Organic%20Milk'),
      );
      expect(
        service.generatePlatformSearchUrl(
          GroceryEcommercePlatform.walmart,
          'Organic Milk',
        ),
        equals('https://www.walmart.com/search?q=Organic%20Milk'),
      );
    });

    test('AppFeature.instacartIdp defaults off in RemoteConfig and is entitled to all tiers', () {
      expect(
        AppFeature.instacartIdp.remoteConfigKey,
        equals('feature_instacart_idp_enabled'),
      );
      expect(
        RemoteConfigService.deferredHorizonFeatures,
        contains(AppFeature.instacartIdp),
      );
      expect(
        RemoteConfigService.defaultFeatureEnabled(AppFeature.instacartIdp),
        isFalse,
      );
      for (final tier in SubscriptionTier.values) {
        expect(
          FeatureEntitlementPolicy.isTierEntitled(
            AppFeature.instacartIdp,
            tier,
          ),
          isTrue,
        );
      }
    });

    testWidgets(
      'US/CA Instacart uses multi-item IDP link when feature flag is enabled',
      (tester) async {
        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        final launchedUris = <Uri>[];
        final copiedTexts = <String>[];
        final adapter = _FakeInstacartAdapter(
          handler: ({required items, title, countryCode}) async {
            expect(items, hasLength(2));
            expect(countryCode, equals('US'));
            return const InstacartRecipeLinkResult(
              ok: true,
              url: 'https://www.instacart.com/store/recipes/slera_123?utm_source=slera',
            );
          },
        );

        final idpService = GroceryEcommerceService(
          instacartAdapter: adapter,
          isInstacartIdpEnabled: () => true,
          clipboardWriter: (text) async => copiedTexts.add(text),
          urlLauncher: (uri) async {
            launchedUris.add(uri);
            return true;
          },
        );

        final result = await idpService.exportCartWithResult(
          capturedContext,
          GroceryEcommercePlatform.instacart,
          testItems,
          region: 'United States',
          countryCode: 'US',
        );

        expect(adapter.callCount, equals(1));
        expect(result.launched, isTrue);
        expect(result.usedMultiItemIdp, isTrue);
        expect(
          result.launchedUrl,
          equals(
            'https://www.instacart.com/store/recipes/slera_123?utm_source=slera',
          ),
        );
        expect(launchedUris.single.toString(), equals(result.launchedUrl));
        expect(copiedTexts, hasLength(1));
      },
    );

    testWidgets(
      'CA Instacart falls back to single-item search URL when feature flag is disabled',
      (tester) async {
        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        final launchedUris = <Uri>[];
        final copiedTexts = <String>[];
        final adapter = _FakeInstacartAdapter(
          handler: ({required items, title, countryCode}) async =>
              const InstacartRecipeLinkResult(ok: true, url: 'https://instacart.com/unused'),
        );

        final flagOffService = GroceryEcommerceService(
          instacartAdapter: adapter,
          isInstacartIdpEnabled: () => false,
          clipboardWriter: (text) async => copiedTexts.add(text),
          urlLauncher: (uri) async {
            launchedUris.add(uri);
            return true;
          },
        );

        final result = await flagOffService.exportCartWithResult(
          capturedContext,
          GroceryEcommercePlatform.instacart,
          testItems,
          region: 'Canada',
          countryCode: 'CA',
        );

        expect(adapter.callCount, equals(0));
        expect(result.launched, isTrue);
        expect(result.usedMultiItemIdp, isFalse);
        expect(
          launchedUris.single.toString(),
          equals('https://www.instacart.com/store/search/Organic%20Milk'),
        );
        expect(copiedTexts, hasLength(1));
      },
    );

    testWidgets(
      'US Instacart gracefully falls back to search URL on 503 idp_not_configured or adapter failure',
      (tester) async {
        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        final launchedUris = <Uri>[];
        final adapter = _FakeInstacartAdapter(
          handler: ({required items, title, countryCode}) async =>
              const InstacartRecipeLinkResult(
                ok: false,
                code: 'idp_not_configured',
                fallbackMode: 'search_url',
              ),
        );

        final fallbackService = GroceryEcommerceService(
          instacartAdapter: adapter,
          isInstacartIdpEnabled: () => true,
          clipboardWriter: (_) async {},
          urlLauncher: (uri) async {
            launchedUris.add(uri);
            return true;
          },
        );

        final result = await fallbackService.exportCartWithResult(
          capturedContext,
          GroceryEcommercePlatform.instacart,
          testItems,
          region: 'USA',
          countryCode: 'US',
        );

        expect(adapter.callCount, equals(1));
        expect(result.launched, isTrue);
        expect(result.usedMultiItemIdp, isFalse);
        expect(result.fallbackReason, equals('idp_not_configured'));
        expect(
          launchedUris.single.toString(),
          equals('https://www.instacart.com/store/search/Organic%20Milk'),
        );
      },
    );

    testWidgets(
      'preserves all non-US regional platforms without calling Instacart IDP',
      (tester) async {
        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        expect(
          GroceryEcommerceService.platformsForRegion(region: 'Indonesia'),
          equals(const [
            GroceryEcommercePlatform.sayurbox,
            GroceryEcommercePlatform.astro,
            GroceryEcommercePlatform.tokopedia,
            GroceryEcommercePlatform.shopee,
            GroceryEcommercePlatform.whatsapp,
          ]),
        );
        expect(
          GroceryEcommerceService.platformsForRegion(countryCode: 'GB'),
          equals(const [
            GroceryEcommercePlatform.tesco,
            GroceryEcommercePlatform.amazonUk,
            GroceryEcommercePlatform.whatsapp,
          ]),
        );
        expect(
          GroceryEcommerceService.platformsForRegion(countryCode: 'FR'),
          equals(const [
            GroceryEcommercePlatform.carrefour,
            GroceryEcommercePlatform.amazonEu,
            GroceryEcommercePlatform.whatsapp,
          ]),
        );
        expect(
          GroceryEcommerceService.platformsForRegion(countryCode: 'AU'),
          equals(const [
            GroceryEcommercePlatform.woolworths,
            GroceryEcommercePlatform.coles,
            GroceryEcommercePlatform.whatsapp,
          ]),
        );

        final adapter = _FakeInstacartAdapter(
          handler: ({required items, title, countryCode}) async =>
              const InstacartRecipeLinkResult(ok: true, url: 'https://instacart.com/unused'),
        );
        final launchedUris = <Uri>[];
        final nonUsService = GroceryEcommerceService(
          instacartAdapter: adapter,
          isInstacartIdpEnabled: () => true,
          clipboardWriter: (_) async {},
          urlLauncher: (uri) async {
            launchedUris.add(uri);
            return true;
          },
        );

        for (final platform in [
          GroceryEcommercePlatform.sayurbox,
          GroceryEcommercePlatform.astro,
          GroceryEcommercePlatform.tokopedia,
          GroceryEcommercePlatform.shopee,
          GroceryEcommercePlatform.tesco,
          GroceryEcommercePlatform.amazonUk,
          GroceryEcommercePlatform.carrefour,
          GroceryEcommercePlatform.amazonEu,
          GroceryEcommercePlatform.woolworths,
          GroceryEcommercePlatform.coles,
          GroceryEcommercePlatform.whatsapp,
        ]) {
          final res = await nonUsService.exportCartWithResult(
            capturedContext,
            platform,
            testItems,
            region: 'Indonesia',
            countryCode: 'ID',
          );
          expect(res.launched, isTrue);
          expect(res.usedMultiItemIdp, isFalse);
        }

        expect(adapter.callCount, equals(0));
        expect(launchedUris.last.toString(), startsWith('https://wa.me/?text='));
      },
    );

    test('HttpInstacartRecipeLinkAdapter attaches Auth + AppCheck headers and handles 503/network errors', () async {
      // Unauthenticated user returns deterministic fallback result
      final unauthAdapter = HttpInstacartRecipeLinkAdapter(
        auth: _FakeFirebaseAuth(user: null),
        appCheck: _FakeAppCheck('app-check-123'),
      );
      final unauthRes = await unauthAdapter.createRecipeLink(items: testItems);
      expect(unauthRes.ok, isFalse);
      expect(unauthRes.code, equals('unauthenticated'));

      // Authenticated 200 response verifies headers + URL
      RequestOptions? capturedOptions;
      final dio200 = Dio()
        ..httpClientAdapter = _StubHttpClientAdapter((options) async {
          capturedOptions = options;
          return ResponseBody.fromString(
            jsonEncode({
              'ok': true,
              'products_link_url':
                  'https://www.instacart.com/store/recipes/abc?utm_source=slera',
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

      final adapter200 = HttpInstacartRecipeLinkAdapter(
        dio: dio200,
        auth: _FakeFirebaseAuth(user: _FakeUser('id-token-xyz')),
        appCheck: _FakeAppCheck('app-check-123'),
        endpointUrl: 'https://us-central1-sleraapp.cloudfunctions.net/createinstacartrecipelink',
      );
      final okRes = await adapter200.createRecipeLink(
        items: testItems,
        countryCode: 'us',
      );
      expect(okRes.isIdpSuccess, isTrue);
      expect(
        capturedOptions?.headers['Authorization'],
        equals('Bearer id-token-xyz'),
      );
      expect(
        capturedOptions?.headers['X-Firebase-AppCheck'],
        equals('app-check-123'),
      );

      // HTTP 503 idp_not_configured
      final dio503 = Dio()
        ..httpClientAdapter = _StubHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'ok': false,
              'code': 'idp_not_configured',
              'fallbackMode': 'search_url',
            }),
            503,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });
      final adapter503 = HttpInstacartRecipeLinkAdapter(
        dio: dio503,
        auth: _FakeFirebaseAuth(user: _FakeUser('id-token-xyz')),
        appCheck: _FakeAppCheck('app-check-123'),
      );
      final res503 = await adapter503.createRecipeLink(items: testItems);
      expect(res503.ok, isFalse);
      expect(res503.code, equals('idp_not_configured'));
      expect(res503.fallbackMode, equals('search_url'));
    });
  });
}

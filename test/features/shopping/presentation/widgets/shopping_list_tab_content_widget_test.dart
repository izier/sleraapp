import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/shopping/domain/entities/regional_price_index.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_list_provider.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_price_estimate_provider.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_selection_provider.dart';
import 'package:slera/features/shopping/presentation/widgets/shopping_list_tab_content.dart';
import 'package:slera/features/shopping/presentation/widgets/subwidgets/shopping_summary_card.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/providers/app_settings_provider.dart';
import 'package:slera/shared/widgets/layout/app_empty_state.dart';

class TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

class _FakeHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeHttpClientRequest();
}

class _FakeHttpClientRequest extends Fake implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse();
}

class _FakeHttpClientResponse extends Fake implements HttpClientResponse {
  static final Uint8List _transparentPng = Uint8List.fromList([
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  @override
  int get statusCode => 200;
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
    return Stream<List<int>>.value(_transparentPng).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

class MockAppSettingsNotifier extends AppSettingsNotifier {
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

class MockPersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty();
}

class MockAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  MockAuthNotifier(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() {
    HttpOverrides.global = TestHttpOverrides();
  });

  final nowMs = DateTime.now().millisecondsSinceEpoch;

  final sampleItems = [
    ShoppingListItem(
      id: 'shop-1',
      name: 'garlic',
      quantity: '2 cloves',
      quantityValue: 2.0,
      category: 'Produce',
      storageType: 'Dry',
      isChecked: false,
      pantrySynced: false,
      createdAt: nowMs,
      price: 5000.0,
      currency: 'IDR',
    ),
    ShoppingListItem(
      id: 'shop-2',
      name: 'olive oil',
      quantity: '500 ml',
      quantityValue: 500.0,
      category: 'Pantry',
      storageType: 'Dry',
      isChecked: true,
      pantrySynced: false,
      createdAt: nowMs,
      price: 85000.0,
      currency: 'IDR',
    ),
  ];

  Widget createTestWidget({required List<ShoppingListItem> items}) {
    return ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => MockAppSettingsNotifier()),
        authStateProvider.overrideWith(
          (ref) => MockAuthNotifier(const AsyncValue.data(null)),
        ),
        shoppingListProvider.overrideWithValue(AsyncValue.data(items)),
        shoppingSelectionModeProvider.overrideWith((ref) => false),
        selectedShoppingItemIdsProvider.overrideWith((ref) => {}),
        personalizationProvider.overrideWith(() => MockPersonalizationNotifier()),
        shoppingTripPriceEstimateProvider.overrideWith(
          (ref) => const ShoppingTripPriceEstimate(
            region: 'DKI Jakarta',
            city: 'Jakarta Selatan',
            currency: 'IDR',
            items: [],
          ),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        home: const Scaffold(body: ShoppingListTabContent(primary: false)),
      ),
    );
  }

  group('ShoppingListTabContent Widget Tests', () {
    testWidgets('renders empty state when shopping list is empty', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createTestWidget(items: const []));
      await tester.pumpAndSettle();

      expect(find.byType(AppEmptyState), findsOneWidget);
    });

    testWidgets(
      'renders items and ShoppingSummaryCard when items exist',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(createTestWidget(items: sampleItems));
        await tester.pumpAndSettle();

        expect(find.byType(ShoppingSummaryCard), findsOneWidget);
        expect(find.byType(ShoppingListTabContent), findsOneWidget);
        expect(find.byTooltip('Add by voice'), findsOneWidget);
      },
    );
  });
}

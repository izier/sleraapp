import 'dart:io';
import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/feature_flags/feature_flag_service.dart';
import 'package:slera/features/home/presentation/widgets/home_dashboard_widgets.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_list_provider.dart';
import 'package:slera/features/social/presentation/providers/video_post_provider.dart';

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

  testWidgets('FoodReelsCarouselWidget renders correctly', (tester) async {
    final mockPost = VideoPost(
      id: 'post_1',
      creatorId: 'mock_creator',
      creatorName: 'Chef Michael',
      creatorAvatar: 'avatar',
      videoUrl: 'video',
      caption: 'Secrets for Carbonara 🍳',
      category: 'cooking_hacks',
      thumbnail: 'thumb',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          videoPostsProvider.overrideWith((ref) => Stream.value([mockPost])),
          isFeatureGloballyEnabledProvider(
            AppFeature.bitesVideoFeed,
          ).overrideWithValue(true),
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
            body: SingleChildScrollView(child: FoodReelsCarouselWidget()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Slera Bites'), findsOneWidget);
    expect(find.text('See More'), findsOneWidget);
    expect(find.text('@Chef Michael'), findsOneWidget);
  });

  testWidgets('FoodReelsCarouselWidget hides completely when globally disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          videoPostsProvider.overrideWith((ref) => Stream.value(const [])),
          isFeatureGloballyEnabledProvider(
            AppFeature.bitesVideoFeed,
          ).overrideWithValue(false),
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
            body: SingleChildScrollView(child: FoodReelsCarouselWidget()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Slera Bites'), findsNothing);
    expect(find.byType(SizedBox), findsWidgets);
  });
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

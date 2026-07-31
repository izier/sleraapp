import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/ads/banner_ad_widget.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/services/ads/ad_service.dart';

class MockAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  MockAuthNotifier(AppUser? user) : super(AsyncValue.data(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _MockHttpOverrides();
  });

  testWidgets('BannerAdWidget renders for Free tier users', (tester) async {
    const mockFreeUser = AppUser(
      id: 'user_1',
      email: 'free@slera.app',
      username: 'free_cook',
      displayName: 'Free Cook',
      subscriptionTier: SubscriptionTier.free,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => MockAuthNotifier(mockFreeUser),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: Scaffold(body: BannerAdWidget()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify it renders the ad layout (e.g. AD badge or upgrade action)
    expect(find.text('SPONSORED'), findsOneWidget);
    expect(find.byType(BannerAdWidget), findsOneWidget);
  });

  testWidgets('BannerAdWidget is hidden for Premium users', (tester) async {
    const mockPremiumUser = AppUser(
      id: 'user_2',
      email: 'pro@slera.app',
      username: 'pro_chef',
      displayName: 'Pro Chef',
      subscriptionTier: SubscriptionTier.pro,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => MockAuthNotifier(mockPremiumUser),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: Scaffold(body: BannerAdWidget()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify nothing is rendered (SizedBox.shrink)
    expect(find.text('SPONSORED'), findsNothing);

    final sizedBoxFinder = find.descendant(
      of: find.byType(BannerAdWidget),
      matching: find.byType(SizedBox),
    );
    expect(sizedBoxFinder, findsOneWidget);
  });

  test('AdService grants reward on rewarded ad fallback', () {
    final adService = AdService();
    int rewardedAmount = 0;
    bool isCompleted = false;

    adService.showRewardedAd(
      onUserRewarded: (amount) {
        rewardedAmount = amount;
      },
      onAdDismissedOrFailed: () {
        isCompleted = true;
      },
    );

    expect(rewardedAmount, equals(5));
    expect(isCompleted, isTrue);
  });

  test('AdService bypasses interstitial ad for Pro users', () {
    final adService = AdService();
    // Does not throw and bypasses ad
    expect(
      () => adService.showInterstitialAd(userTier: SubscriptionTier.pro),
      returnsNormally,
    );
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

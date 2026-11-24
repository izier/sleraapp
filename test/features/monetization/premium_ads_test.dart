import 'dart:io';
import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/ai_credit_snapshot_provider.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/ads/ad_service.dart';
import 'package:slera/services/feature_flags/feature_flag_service.dart';
import 'package:slera/shared/widgets/ads/earn_ai_credits_ad_button.dart';
import 'package:slera/shared/widgets/ads/slera_banner_ad.dart';
import 'package:slera/shared/widgets/ads/slera_native_ad_card.dart';

class MockAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  MockAuthNotifier(AppUser? user) : super(AsyncValue.data(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = _MockHttpOverrides();
  });

  setUp(() {
    AdService.resetForTesting();
  });

  tearDown(() {
    AdService.resetForTesting();
    debugDefaultTargetPlatformOverride = null;
  });

  test('AdService.resolveAdUnitId resolves defines, env, test, and release safety', () {
    expect(
      AdService.resolveAdUnitId(
        dartDefineValue: 'ca-app-pub-123/456',
        dotenvKey: 'ADMOB_ANDROID_BANNER_ID',
        testUnitId: 'ca-app-pub-test/banner',
        isReleaseMode: true,
        envLookup: (_) => 'ca-app-pub-env/789',
      ),
      'ca-app-pub-123/456',
    );

    expect(
      AdService.resolveAdUnitId(
        dartDefineValue: '',
        dotenvKey: 'ADMOB_ANDROID_BANNER_ID',
        testUnitId: 'ca-app-pub-test/banner',
        isReleaseMode: true,
        envLookup: (_) => 'ca-app-pub-env/789',
      ),
      'ca-app-pub-env/789',
    );

    expect(
      AdService.resolveAdUnitId(
        dartDefineValue: '',
        dotenvKey: 'ADMOB_ANDROID_BANNER_ID',
        testUnitId: 'ca-app-pub-test/banner',
        isReleaseMode: false,
        envLookup: (_) => '',
      ),
      'ca-app-pub-test/banner',
    );

    expect(
      AdService.resolveAdUnitId(
        dartDefineValue: '',
        dotenvKey: 'ADMOB_ANDROID_BANNER_ID',
        testUnitId: 'ca-app-pub-test/banner',
        isReleaseMode: true,
        envLookup: (_) => '',
      ),
      isNull,
    );
  });

  test('AdService gating respects user tier and global feature kill-switch', () {
    const freeUser = AppUser(
      id: 'u1',
      email: 'free@slera.app',
      subscriptionTier: SubscriptionTier.free,
    );
    final plusUser = freeUser.copyWith(subscriptionTier: SubscriptionTier.plus);
    final proUser = freeUser.copyWith(subscriptionTier: SubscriptionTier.pro);

    final enabledContainer = ProviderContainer(
      overrides: [
        isFeatureGloballyEnabledProvider(
          AppFeature.ads,
        ).overrideWithValue(true),
        featureFlagServiceProvider.overrideWithValue(
          _EnabledAdsFeatureFlagService(),
        ),
      ],
    );
    addTearDown(enabledContainer.dispose);

    final enabledAdService = enabledContainer.read(adServiceProvider);
    expect(enabledAdService.shouldShowAds(plusUser), isFalse);
    expect(enabledAdService.shouldShowAds(proUser), isFalse);
    expect(enabledAdService.shouldShowAds(freeUser), isTrue);

    final inheritedHouseholdContainer = ProviderContainer(
      overrides: [
        featureFlagServiceProvider.overrideWithValue(
          _EnabledAdsFeatureFlagService(),
        ),
        effectiveSubscriptionTierProvider.overrideWithValue(
          const AsyncData(SubscriptionTier.plus),
        ),
      ],
    );
    addTearDown(inheritedHouseholdContainer.dispose);
    expect(
      inheritedHouseholdContainer.read(adServiceProvider).shouldShowAds(freeUser),
      isFalse,
    );

    final disabledContainer = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => MockAuthNotifier(freeUser)),
        isFeatureGloballyEnabledProvider(
          AppFeature.ads,
        ).overrideWithValue(false),
        featureFlagServiceProvider.overrideWithValue(
          _DisabledAdsFeatureFlagService(),
        ),
      ],
    );
    addTearDown(disabledContainer.dispose);
    expect(
      disabledContainer.read(adServiceProvider).shouldShowAds(freeUser),
      isFalse,
    );
  });

  test('AdService does not grant free reward when rewarded ad is unavailable', () async {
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
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(rewardedAmount, equals(0));
    expect(isCompleted, isTrue);
  });

  test('AdService exposes native ad unit IDs and SSV options cleanly', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final adService = AdService();
    expect(adService.nativeAdUnitId, isNotNull);
    expect(adService.rewardedAdUnitId, isNotNull);

    final ssv = AdService.buildRewardedSsvOptions(
      userId: ' u_free ',
      customData: ' account=user_u_free ',
    );
    expect(ssv, isA<ServerSideVerificationOptions>());
    expect(ssv.userId, 'u_free');
    expect(ssv.customData, 'account=user_u_free');

    const expiredPlus = AppUser(
      id: 'u_exp',
      email: 'exp@slera.app',
      subscriptionTier: SubscriptionTier.plus,
      subscriptionStatus: SubscriptionStatus.expired,
      subscriptionExpiresAtMillis: 1000,
    );
    expect(adService.shouldShowAds(expiredPlus), isTrue);
  });

  testWidgets(
    'SleraNativeAdCard & SleraBannerAd collapse to SizedBox.shrink when ads disabled or desktop',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              isFeatureEnabledProvider(AppFeature.ads).overrideWithValue(true),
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
                body: Column(
                  children: [SleraBannerAd(), SleraNativeAdCard()],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(SizedBox), findsWidgets);
        expect(tester.getSize(find.byType(SleraBannerAd)), Size.zero);
        expect(tester.getSize(find.byType(SleraNativeAdCard)), Size.zero);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              isFeatureEnabledProvider(AppFeature.ads).overrideWithValue(false),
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
                body: Column(
                  children: [SleraBannerAd(), SleraNativeAdCard(compact: true)],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.getSize(find.byType(SleraBannerAd)), Size.zero);
        expect(tester.getSize(find.byType(SleraNativeAdCard)), Size.zero);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets(
    'EarnAiCreditsAdButton shows only for signed-in Free users under daily cap',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        const freeUser = AppUser(
          id: 'u_free',
          email: 'free@slera.app',
          subscriptionTier: SubscriptionTier.free,
        );
        final plusUser = freeUser.copyWith(
          subscriptionTier: SubscriptionTier.plus,
        );

        AiCreditSnapshot makeSnapshot(
          int usedToday,
          SubscriptionTier tier, {
          int usedThisMonth = 0,
        }) {
          return AiCreditSnapshot(
            accountId: 'user_${freeUser.id}',
            periodId: '2026-11',
            tier: tier,
            entitlement: AiCreditPolicy.entitlementFor(tier),
            monthlyGranted: AiCreditPolicy.entitlementFor(tier).monthlyCredits,
            monthlyUsed: 10,
            dailyGuardrail: AiCreditPolicy.entitlementFor(tier).dailyGuardrail,
            dailyUsed: 0,
            bonusCredits: 0,
            rewardedAdsUsedToday: usedToday,
            rewardedAdsDailyCap: AiCreditPolicy.rewardedAdDailyCap,
            rewardedAdsUsedThisMonth: usedThisMonth,
            rewardedAdsMonthlyCap: AiCreditPolicy.rewardedAdMonthlyCap,
            monthlyResetAt: DateTime.utc(2026, 12, 1),
            dailyResetAt: DateTime.utc(2026, 11, 24),
            isEstimated: false,
            isSignedIn: true,
          );
        }

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              isFeatureEnabledProvider(AppFeature.ads).overrideWithValue(true),
              authStateProvider.overrideWith((ref) => MockAuthNotifier(freeUser)),
              aiCreditSnapshotProvider.overrideWith(
                (ref) => Stream.value(makeSnapshot(1, SubscriptionTier.free)),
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
              home: Scaffold(body: EarnAiCreditsAdButton()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Watch ad (+1 Spark)'), findsOneWidget);
        expect(find.textContaining('1 of 2 bonus ads left today'), findsOneWidget);

        // Daily cap reached (2/2) disables CTA with clear reset message
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              isFeatureEnabledProvider(AppFeature.ads).overrideWithValue(true),
              authStateProvider.overrideWith((ref) => MockAuthNotifier(freeUser)),
              aiCreditSnapshotProvider.overrideWith(
                (ref) => Stream.value(makeSnapshot(2, SubscriptionTier.free)),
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
              home: Scaffold(body: EarnAiCreditsAdButton(compact: true)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Daily bonus ad limit reached (2/day). Resets 00:00 UTC.'),
          findsOneWidget,
        );

        // Monthly cap reached (15/15) disables CTA even when daily usedToday is 0
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              isFeatureEnabledProvider(AppFeature.ads).overrideWithValue(true),
              authStateProvider.overrideWith((ref) => MockAuthNotifier(freeUser)),
              aiCreditSnapshotProvider.overrideWith(
                (ref) => Stream.value(
                  makeSnapshot(0, SubscriptionTier.free, usedThisMonth: 15),
                ),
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
              home: Scaffold(body: EarnAiCreditsAdButton(compact: true)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Monthly bonus ad limit reached (15/month). Resets next month.',
          ),
          findsOneWidget,
        );

        // Hidden completely for Plus users
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              isFeatureEnabledProvider(AppFeature.ads).overrideWithValue(false),
              authStateProvider.overrideWith((ref) => MockAuthNotifier(plusUser)),
              aiCreditSnapshotProvider.overrideWith(
                (ref) => Stream.value(makeSnapshot(0, SubscriptionTier.plus)),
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
              home: Scaffold(body: EarnAiCreditsAdButton()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Watch ad (+1 Spark)'), findsNothing);
        expect(tester.getSize(find.byType(EarnAiCreditsAdButton)), Size.zero);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );
}

class _EnabledAdsFeatureFlagService extends Fake
    implements FeatureFlagService {
  _EnabledAdsFeatureFlagService();

  @override
  bool isGloballyEnabled(AppFeature feature) => true;
}

class _DisabledAdsFeatureFlagService extends Fake
    implements FeatureFlagService {
  _DisabledAdsFeatureFlagService();

  @override
  bool isGloballyEnabled(AppFeature feature) => false;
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

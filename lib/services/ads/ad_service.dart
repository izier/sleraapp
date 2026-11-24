import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/feature_flags/app_features.dart';
import '../../core/monetization/ai_credit_policy.dart';
import '../../core/monetization/ai_credit_snapshot_provider.dart';
import '../../core/monetization/feature_entitlement_policy.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../feature_flags/feature_flag_service.dart';

final adServiceProvider = Provider<AdService>((ref) {
  final service = AdService(ref);
  ref.onDispose(service.dispose);
  return service;
});

const String _defineAndroidBannerId = String.fromEnvironment(
  'ADMOB_ANDROID_BANNER_ID',
);
const String _defineIosBannerId = String.fromEnvironment(
  'ADMOB_IOS_BANNER_ID',
);
const String _defineAndroidNativeId = String.fromEnvironment(
  'ADMOB_ANDROID_NATIVE_ID',
);
const String _defineIosNativeId = String.fromEnvironment(
  'ADMOB_IOS_NATIVE_ID',
);
const String _defineAndroidRewardedId = String.fromEnvironment(
  'ADMOB_ANDROID_REWARDED_ID',
);
const String _defineIosRewardedId = String.fromEnvironment(
  'ADMOB_IOS_REWARDED_ID',
);

class AdService {
  AdService([this._ref]);

  final Ref? _ref;

  static const int _maxPreloadAttempts = 3;

  static bool _isInitialized = false;
  static bool _sdkUnavailable = false;
  static Future<void>? _initFuture;
  static bool _canRequestAds = true;

  /// Official Google Mobile Ads Test Unit IDs (debug/profile fallback only).
  static const String _testAndroidBannerId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testIosBannerId =
      'ca-app-pub-3940256099942544/2934735716';

  static const String _testAndroidNativeId =
      'ca-app-pub-3940256099942544/2247696110';
  static const String _testIosNativeId =
      'ca-app-pub-3940256099942544/3986624511';

  static const String _testAndroidRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testIosRewardedId =
      'ca-app-pub-3940256099942544/1712485694';

  RewardedAd? _preloadedRewardedAd;
  bool _isLoadingRewarded = false;
  int _rewardedLoadAttempts = 0;
  Timer? _rewardedRetryTimer;

  bool _isDisposed = false;

  bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool get isSdkAvailable => _isInitialized && !_sdkUnavailable;

  bool get isSdkUnavailable => _sdkUnavailable;

  bool get canRequestAds => _canRequestAds;

  bool get isGloballyEnabled {
    final ref = _ref;
    if (ref == null) return true;
    return ref.read(featureFlagServiceProvider).isGloballyEnabled(
      AppFeature.ads,
    );
  }

  /// Builds AdMob Server-Side Verification options carrying the Slera user ID.
  static ServerSideVerificationOptions buildRewardedSsvOptions({
    required String userId,
    String? customData,
  }) {
    final trimmedUid = userId.trim();
    final trimmedCustom = customData?.trim();
    return ServerSideVerificationOptions(
      userId: trimmedUid,
      customData: trimmedCustom == null || trimmedCustom.isEmpty
          ? null
          : trimmedCustom,
    );
  }

  @visibleForTesting
  static void resetForTesting() {
    _isInitialized = false;
    _sdkUnavailable = false;
    _initFuture = null;
    _canRequestAds = true;
  }

  @visibleForTesting
  static String? resolveAdUnitId({
    required String dartDefineValue,
    required String dotenvKey,
    required String testUnitId,
    bool isReleaseMode = kReleaseMode,
    String? Function(String key)? envLookup,
  }) {
    final defined = dartDefineValue.trim();
    if (defined.isNotEmpty) {
      return defined;
    }

    String? envValue;
    try {
      envValue =
          envLookup != null ? envLookup(dotenvKey) : dotenv.env[dotenvKey];
    } catch (_) {
      envValue = null;
    }
    final cleanedEnv = envValue?.trim();
    if (cleanedEnv != null && cleanedEnv.isNotEmpty) {
      return cleanedEnv;
    }

    if (!isReleaseMode) {
      return testUnitId;
    }
    return null;
  }

  /// Requests UMP consent status before initializing the Mobile Ads SDK.
  Future<bool> _gatherConsent() async {
    try {
      await ConsentInformation.instance.canRequestAds();
    } on MissingPluginException {
      _sdkUnavailable = true;
      return false;
    } catch (_) {
      // Proceed on real devices if pre-check throws a transient platform error.
    }

    var consentInfoUpdated = false;
    final updateCompleter = Completer<void>();
    void finishUpdate() {
      if (!updateCompleter.isCompleted) {
        updateCompleter.complete();
      }
    }

    final updateTimeout = Timer(const Duration(seconds: 5), finishUpdate);
    runZonedGuarded(
      () {
        ConsentInformation.instance.requestConsentInfoUpdate(
          ConsentRequestParameters(),
          () {
            consentInfoUpdated = true;
            finishUpdate();
          },
          (_) => finishUpdate(),
        );
      },
      (_, _) => finishUpdate(),
    );
    await updateCompleter.future;
    updateTimeout.cancel();

    if (!consentInfoUpdated) {
      return true;
    }

    final formCompleter = Completer<void>();
    void finishForm() {
      if (!formCompleter.isCompleted) {
        formCompleter.complete();
      }
    }

    final formTimeout = Timer(const Duration(seconds: 5), finishForm);
    runZonedGuarded(
      () {
        ConsentForm.loadAndShowConsentFormIfRequired((_) => finishForm());
      },
      (_, _) => finishForm(),
    );
    await formCompleter.future;
    formTimeout.cancel();

    try {
      return await ConsentInformation.instance.canRequestAds();
    } catch (_) {
      return true;
    }
  }

  /// Initializes Mobile Ads SDK safely once per app lifecycle after UMP check.
  Future<void> initialize() async {
    if (!isSupportedPlatform ||
        _isInitialized ||
        _sdkUnavailable ||
        !isGloballyEnabled) {
      return;
    }

    if (_initFuture != null) {
      return _initFuture;
    }

    _initFuture = () async {
      try {
        _canRequestAds = await _gatherConsent();
        if (_sdkUnavailable || !_canRequestAds || _isDisposed) return;
        await MobileAds.instance.initialize();
        _isInitialized = true;
      } on MissingPluginException {
        _sdkUnavailable = true;
      } catch (_) {
        // Gracefully ignore initialization failure on desktop/emulators.
      } finally {
        _initFuture = null;
      }
    }();

    return _initFuture;
  }

  bool canShowAdsForTier(SubscriptionTier tier) {
    return isGloballyEnabled &&
        FeatureEntitlementPolicy.isTierEntitled(AppFeature.ads, tier);
  }

  /// Returns whether ads should be displayed to the specified user.
  bool shouldShowAds(AppUser? user) {
    final personalTier =
        user?.effectiveSubscriptionTier() ?? SubscriptionTier.free;
    var effectiveTier = personalTier;
    try {
      final householdTier =
          _ref?.read(effectiveSubscriptionTierProvider).asData?.value ??
          personalTier;
      if (householdTier.index > effectiveTier.index) {
        effectiveTier = householdTier;
      }
    } catch (_) {}
    return canShowAdsForTier(effectiveTier);
  }

  /// Returns configured Banner Ad Unit ID for the active mobile platform, or null.
  String? get bannerAdUnitId {
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => resolveAdUnitId(
        dartDefineValue: _defineAndroidBannerId,
        dotenvKey: 'ADMOB_ANDROID_BANNER_ID',
        testUnitId: _testAndroidBannerId,
      ),
      TargetPlatform.iOS => resolveAdUnitId(
        dartDefineValue: _defineIosBannerId,
        dotenvKey: 'ADMOB_IOS_BANNER_ID',
        testUnitId: _testIosBannerId,
      ),
      _ => null,
    };
  }

  /// Returns configured Native Advanced Ad Unit ID for the active mobile platform, or null.
  String? get nativeAdUnitId {
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => resolveAdUnitId(
        dartDefineValue: _defineAndroidNativeId,
        dotenvKey: 'ADMOB_ANDROID_NATIVE_ID',
        testUnitId: _testAndroidNativeId,
      ),
      TargetPlatform.iOS => resolveAdUnitId(
        dartDefineValue: _defineIosNativeId,
        dotenvKey: 'ADMOB_IOS_NATIVE_ID',
        testUnitId: _testIosNativeId,
      ),
      _ => null,
    };
  }

  /// Returns configured Rewarded Ad Unit ID for the active mobile platform, or null.
  String? get rewardedAdUnitId {
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => resolveAdUnitId(
        dartDefineValue: _defineAndroidRewardedId,
        dotenvKey: 'ADMOB_ANDROID_REWARDED_ID',
        testUnitId: _testAndroidRewardedId,
      ),
      TargetPlatform.iOS => resolveAdUnitId(
        dartDefineValue: _defineIosRewardedId,
        dotenvKey: 'ADMOB_IOS_REWARDED_ID',
        testUnitId: _testIosRewardedId,
      ),
      _ => null,
    };
  }

  /// Preloads a rewarded ad with capped exponential retry backoff.
  Future<void> preloadRewardedAd({
    ServerSideVerificationOptions? ssvOptions,
  }) async {
    if (_isDisposed ||
        !isSupportedPlatform ||
        !isGloballyEnabled ||
        !_canRequestAds) {
      return;
    }
    if (_preloadedRewardedAd != null || _isLoadingRewarded) return;
    final unitId = rewardedAdUnitId;
    if (unitId == null) return;

    _isLoadingRewarded = true;
    try {
      if (!_isInitialized) {
        await initialize();
      }
      if (_isDisposed || !_isInitialized || !_canRequestAds) {
        _isLoadingRewarded = false;
        return;
      }

      await RewardedAd.load(
        adUnitId: unitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _isLoadingRewarded = false;
            _rewardedLoadAttempts = 0;
            if (_isDisposed) {
              ad.dispose();
              return;
            }
            if (ssvOptions != null) {
              ad.setServerSideOptions(ssvOptions);
            }
            _preloadedRewardedAd?.dispose();
            _preloadedRewardedAd = ad;
          },
          onAdFailedToLoad: (_) {
            _isLoadingRewarded = false;
            _preloadedRewardedAd = null;
            if (_isDisposed || _rewardedLoadAttempts >= _maxPreloadAttempts) {
              return;
            }
            _rewardedLoadAttempts++;
            final delaySeconds = 1 << _rewardedLoadAttempts;
            _rewardedRetryTimer?.cancel();
            _rewardedRetryTimer = Timer(
              Duration(seconds: delaySeconds),
              () => unawaited(preloadRewardedAd(ssvOptions: ssvOptions)),
            );
          },
        ),
      );
    } catch (_) {
      _isLoadingRewarded = false;
    }
  }

  /// Shows a Rewarded Ad or invokes [onAdDismissedOrFailed] when unavailable.
  void showRewardedAd({
    required void Function(int amount) onUserRewarded,
    required VoidCallback onAdDismissedOrFailed,
    SubscriptionTier? userTier,
    ServerSideVerificationOptions? ssvOptions,
  }) {
    final effectiveTier = userTier ?? SubscriptionTier.free;
    if (!canShowAdsForTier(effectiveTier) ||
        !isSupportedPlatform ||
        !_canRequestAds) {
      onAdDismissedOrFailed();
      return;
    }

    final rewardAdId = rewardedAdUnitId;
    if (rewardAdId == null) {
      onAdDismissedOrFailed();
      return;
    }

    final preloaded = _preloadedRewardedAd;
    if (preloaded != null) {
      _preloadedRewardedAd = null;
      _presentRewardedAd(
        preloaded,
        onUserRewarded: onUserRewarded,
        onAdDismissedOrFailed: onAdDismissedOrFailed,
        ssvOptions: ssvOptions,
      );
      return;
    }

    unawaited(
      _loadAndShowRewardedAd(
        rewardAdId: rewardAdId,
        onUserRewarded: onUserRewarded,
        onAdDismissedOrFailed: onAdDismissedOrFailed,
        ssvOptions: ssvOptions,
      ),
    );
  }

  Future<void> _loadAndShowRewardedAd({
    required String rewardAdId,
    required void Function(int amount) onUserRewarded,
    required VoidCallback onAdDismissedOrFailed,
    ServerSideVerificationOptions? ssvOptions,
  }) async {
    var handled = false;
    void finishOnce() {
      if (!handled) {
        handled = true;
        onAdDismissedOrFailed();
      }
    }

    try {
      if (!_isInitialized) {
        await initialize();
      }
      if (_isDisposed || !_isInitialized || !_canRequestAds) {
        finishOnce();
        return;
      }
      await RewardedAd.load(
        adUnitId: rewardAdId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            if (_isDisposed) {
              ad.dispose();
              finishOnce();
              return;
            }
            handled = true;
            _presentRewardedAd(
              ad,
              onUserRewarded: onUserRewarded,
              onAdDismissedOrFailed: onAdDismissedOrFailed,
              ssvOptions: ssvOptions,
            );
          },
          onAdFailedToLoad: (_) {
            finishOnce();
          },
        ),
      );
    } catch (_) {
      finishOnce();
    }
  }

  void _presentRewardedAd(
    RewardedAd ad, {
    required void Function(int amount) onUserRewarded,
    required VoidCallback onAdDismissedOrFailed,
    ServerSideVerificationOptions? ssvOptions,
  }) {
    if (ssvOptions != null) {
      ad.setServerSideOptions(ssvOptions);
    }
    var completed = false;
    void finish() {
      if (!completed) {
        completed = true;
        onAdDismissedOrFailed();
      }
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        finish();
        unawaited(preloadRewardedAd(ssvOptions: ssvOptions));
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        finish();
        unawaited(preloadRewardedAd(ssvOptions: ssvOptions));
      },
    );
    ad.show(
      onUserEarnedReward: (_, reward) {
        final granted = reward.amount.toInt();
        onUserRewarded(
          granted > 0 ? granted : AiCreditPolicy.rewardedAdCreditGrant,
        );
      },
    );
  }

  void dispose() {
    _isDisposed = true;
    _rewardedRetryTimer?.cancel();
    _preloadedRewardedAd?.dispose();
    _preloadedRewardedAd = null;
  }
}

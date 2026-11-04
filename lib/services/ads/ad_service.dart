import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/feature_flags/app_features.dart';
import '../../core/monetization/ai_credit_policy.dart';
import '../../core/monetization/feature_entitlement_policy.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../feature_flags/feature_flag_service.dart';

final adServiceProvider = Provider<AdService>((ref) => AdService(ref));

class AdService {
  AdService([this._ref]);

  final Ref? _ref;

  static bool _isInitialized = false;
  static Future<void>? _initFuture;

  /// Official Google Mobile Ads Test Unit IDs
  static const String _testAndroidBannerId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testIosBannerId =
      'ca-app-pub-3940256099942544/2934735716';

  static const String _testAndroidInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testIosInterstitialId =
      'ca-app-pub-3940256099942544/4411468910';

  static const String _testAndroidRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testIosRewardedId =
      'ca-app-pub-3940256099942544/1712485694';

  /// Initializes Mobile Ads SDK safely once per app lifecycle.
  Future<void> initialize() async {
    if (kIsWeb || _isInitialized) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }

    final ref = _ref;
    if (ref != null &&
        !ref.read(featureFlagServiceProvider).isGloballyEnabled(AppFeature.ads)) {
      return;
    }

    if (_initFuture != null) {
      return _initFuture;
    }

    _initFuture = () async {
      try {
        await MobileAds.instance.initialize();
        _isInitialized = true;
      } catch (_) {
        // Gracefully ignore initialization failure on desktop/emulators
      } finally {
        _initFuture = null;
      }
    }();

    return _initFuture;
  }

  /// Returns whether ads should be displayed to the specified user.
  /// Users with Plus or Pro subscription tiers receive a 100% ad-free experience,
  /// and the global Remote Config kill-switch (`feature_ads_enabled`) can disable ads for all users.
  bool shouldShowAds(AppUser? user) {
    final ref = _ref;
    if (ref != null &&
        !ref.read(featureFlagServiceProvider).isGloballyEnabled(AppFeature.ads)) {
      return false;
    }
    final tier = user?.subscriptionTier ?? SubscriptionTier.free;
    return FeatureEntitlementPolicy.isTierEntitled(AppFeature.ads, tier);
  }

  /// Returns production or test Banner Ad Unit ID based on platform.
  String get bannerAdUnitId {
    String? envUnitId;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        envUnitId = dotenv.env['ADMOB_ANDROID_BANNER_ID'];
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        envUnitId = dotenv.env['ADMOB_IOS_BANNER_ID'];
      }
    } catch (_) {}

    if (envUnitId != null && envUnitId.isNotEmpty) {
      return envUnitId;
    }

    return defaultTargetPlatform == TargetPlatform.android
        ? _testAndroidBannerId
        : _testIosBannerId;
  }

  /// Returns production or test Interstitial Ad Unit ID based on platform.
  String get interstitialAdUnitId {
    String? envUnitId;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        envUnitId = dotenv.env['ADMOB_ANDROID_INTERSTITIAL_ID'];
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        envUnitId = dotenv.env['ADMOB_IOS_INTERSTITIAL_ID'];
      }
    } catch (_) {}

    if (envUnitId != null && envUnitId.isNotEmpty) {
      return envUnitId;
    }

    return defaultTargetPlatform == TargetPlatform.android
        ? _testAndroidInterstitialId
        : _testIosInterstitialId;
  }

  /// Shows Rewarded Ad or falls back to granting reward if unavailable/non-mobile
  void showRewardedAd({
    required void Function(int amount) onUserRewarded,
    required VoidCallback onAdDismissedOrFailed,
  }) {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      onUserRewarded(5);
      onAdDismissedOrFailed();
      return;
    }

    try {
      if (!_isInitialized) {
        unawaited(initialize());
      }
      final rewardAdId = defaultTargetPlatform == TargetPlatform.android
          ? (dotenv.env['ADMOB_ANDROID_REWARDED_ID'] ?? _testAndroidRewardedId)
          : (dotenv.env['ADMOB_IOS_REWARDED_ID'] ?? _testIosRewardedId);

      RewardedAd.load(
        adUnitId: rewardAdId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) {
                ad.dispose();
                onAdDismissedOrFailed();
              },
              onAdFailedToShowFullScreenContent: (ad, err) {
                ad.dispose();
                onUserRewarded(5);
                onAdDismissedOrFailed();
              },
            );
            ad.show(
              onUserEarnedReward: (ad, reward) {
                onUserRewarded(
                  reward.amount.toInt() > 0 ? reward.amount.toInt() : 5,
                );
              },
            );
          },
          onAdFailedToLoad: (err) {
            onUserRewarded(5);
            onAdDismissedOrFailed();
          },
        ),
      );
    } catch (_) {
      onUserRewarded(5);
      onAdDismissedOrFailed();
    }
  }

  /// Shows Interstitial Ad for free users, bypasses for Pro/Plus users or when globally disabled
  void showInterstitialAd({
    SubscriptionTier? userTier,
    VoidCallback? onAdDismissed,
  }) {
    final ref = _ref;
    if (ref != null &&
        !ref.read(featureFlagServiceProvider).isGloballyEnabled(AppFeature.ads)) {
      onAdDismissed?.call();
      return;
    }

    final effectiveTier = userTier ?? SubscriptionTier.free;
    if (!FeatureEntitlementPolicy.isTierEntitled(AppFeature.ads, effectiveTier)) {
      onAdDismissed?.call();
      return;
    }

    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      onAdDismissed?.call();
      return;
    }

    try {
      if (!_isInitialized) {
        unawaited(initialize());
      }
      InterstitialAd.load(
        adUnitId: interstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) {
                ad.dispose();
                onAdDismissed?.call();
              },
              onAdFailedToShowFullScreenContent: (ad, err) {
                ad.dispose();
                onAdDismissed?.call();
              },
            );
            ad.show();
          },
          onAdFailedToLoad: (err) {
            onAdDismissed?.call();
          },
        ),
      );
    } catch (_) {
      onAdDismissed?.call();
    }
  }
}

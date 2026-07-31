import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/monetization/ai_credit_policy.dart';
import '../../features/auth/domain/entities/app_user.dart';

final adServiceProvider = Provider<AdService>((ref) => AdService());

class AdService {
  AdService();

  static bool _isInitialized = false;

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

    try {
      await MobileAds.instance.initialize();
      _isInitialized = true;
    } catch (_) {
      // Gracefully ignore initialization failure on desktop/emulators
    }
  }

  /// Returns whether ads should be displayed to the specified user.
  /// Users with Plus or Pro subscription tiers receive a 100% ad-free experience.
  bool shouldShowAds(AppUser? user) {
    if (user == null) return true;
    return user.subscriptionTier == SubscriptionTier.free;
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

  /// Shows Interstitial Ad for free users, bypasses for Pro/Plus users
  void showInterstitialAd({
    SubscriptionTier? userTier,
    VoidCallback? onAdDismissed,
  }) {
    if (userTier == SubscriptionTier.plus || userTier == SubscriptionTier.pro) {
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

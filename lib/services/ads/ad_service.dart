import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../../core/monetization/ai_credit_policy.dart';

final adServiceProvider = Provider<AdService>((ref) {
  return AdService();
});

class AdService {
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  bool _isInterstitialLoading = false;
  bool _isRewardedLoading = false;

  bool get _isMobilePlatform {
    if (kIsWeb) return false;
    if (Platform.environment.containsKey('FLUTTER_TEST')) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  String get _interstitialAdUnitId {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'ca-app-pub-3940256099942544/1033173712';
    } else {
      return 'ca-app-pub-3940256099942544/4411468910';
    }
  }

  String get _rewardedAdUnitId {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'ca-app-pub-3940256099942544/5224354917';
    } else {
      return 'ca-app-pub-3940256099942544/1712485313';
    }
  }

  /// Preloads an Interstitial Ad (for video feed transitions / interstitial breaks)
  void loadInterstitialAd() {
    if (!_isMobilePlatform || _isInterstitialLoading || _interstitialAd != null) {
      return;
    }

    _isInterstitialLoading = true;
    try {
      InterstitialAd.load(
        adUnitId: _interstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitialAd = ad;
            _isInterstitialLoading = false;
          },
          onAdFailedToLoad: (error) {
            _interstitialAd = null;
            _isInterstitialLoading = false;
          },
        ),
      );
    } catch (_) {
      _isInterstitialLoading = false;
      _interstitialAd = null;
    }
  }

  /// Shows the preloaded Interstitial Ad if available for Free tier users
  void showInterstitialAd({required SubscriptionTier userTier}) {
    if (userTier == SubscriptionTier.plus || userTier == SubscriptionTier.pro) {
      return; // 100% ad-free for premium users
    }

    if (_interstitialAd != null) {
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _interstitialAd = null;
          loadInterstitialAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _interstitialAd = null;
          loadInterstitialAd();
        },
      );
      _interstitialAd!.show();
      _interstitialAd = null;
    } else {
      loadInterstitialAd();
    }
  }

  /// Preloads a Rewarded Ad (for earning bonus AI credits)
  void loadRewardedAd() {
    if (!_isMobilePlatform || _isRewardedLoading || _rewardedAd != null) {
      return;
    }

    _isRewardedLoading = true;
    try {
      RewardedAd.load(
        adUnitId: _rewardedAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _rewardedAd = ad;
            _isRewardedLoading = false;
          },
          onAdFailedToLoad: (error) {
            _rewardedAd = null;
            _isRewardedLoading = false;
          },
        ),
      );
    } catch (_) {
      _isRewardedLoading = false;
      _rewardedAd = null;
    }
  }

  /// Shows Rewarded Video Ad and triggers callback when user earns reward
  void showRewardedAd({
    required void Function(int amount) onUserRewarded,
    required void Function() onAdDismissedOrFailed,
  }) {
    if (_rewardedAd != null) {
      _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _rewardedAd = null;
          onAdDismissedOrFailed();
          loadRewardedAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _rewardedAd = null;
          onAdDismissedOrFailed();
          loadRewardedAd();
        },
      );

      _rewardedAd!.show(
        onUserEarnedReward: (ad, reward) {
          onUserRewarded(reward.amount.toInt() > 0 ? reward.amount.toInt() : 5);
        },
      );
      _rewardedAd = null;
    } else {
      // Fallback: simulate immediate reward in web/test environment or when ad is unavailable
      onUserRewarded(5);
      onAdDismissedOrFailed();
      loadRewardedAd();
    }
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../core/feature_flags/app_features.dart';
import '../../../core/monetization/ai_credit_policy.dart';
import '../../../core/monetization/ai_credit_snapshot_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/ads/ad_service.dart';
import '../../../services/analytics/kitchen_metrics_tracker.dart';
import '../../../services/feature_flags/feature_flag_service.dart';
import '../buttons/slera_button.dart';
import '../feedback/slera_toast.dart';

/// Strictly opt-in Rewarded Ad button that triggers AdMob Server-Side
/// Verification (`admobssvcallback`) to grant +2 rollover bonus AI credits.
///
/// Visible only to signed-in Free-tier users when `AppFeature.ads` is enabled
/// on supported mobile platforms. Never mints credits on the client.
class EarnAiCreditsAdButton extends ConsumerStatefulWidget {
  const EarnAiCreditsAdButton({
    super.key,
    this.compact = false,
    this.fullWidth = false,
  });

  final bool compact;
  final bool fullWidth;

  @override
  ConsumerState<EarnAiCreditsAdButton> createState() =>
      _EarnAiCreditsAdButtonState();
}

class _EarnAiCreditsAdButtonState extends ConsumerState<EarnAiCreditsAdButton> {
  bool _isShowingAd = false;
  String? _preloadedAccountId;

  String? _userIdFromSnapshot(AiCreditSnapshot? snapshot) {
    if (snapshot == null ||
        !snapshot.isSignedIn ||
        snapshot.tier != SubscriptionTier.free) {
      return null;
    }
    const prefix = 'user_';
    final accountId = snapshot.accountId;
    if (!accountId.startsWith(prefix)) return null;
    final uid = accountId.substring(prefix.length).trim();
    return uid.isEmpty ? null : uid;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybePreload();
  }

  void _maybePreload() {
    final adsEnabled = ref.read(isFeatureEnabledProvider(AppFeature.ads));
    final adService = ref.read(adServiceProvider);
    final snapshot = ref.read(aiCreditSnapshotProvider).asData?.value;
    final userId = _userIdFromSnapshot(snapshot);
    if (!adsEnabled ||
        !adService.isSupportedPlatform ||
        snapshot == null ||
        userId == null ||
        !snapshot.canEarnRewardedAdCredit ||
        _preloadedAccountId == snapshot.accountId) {
      return;
    }

    _preloadedAccountId = snapshot.accountId;
    unawaited(
      adService.preloadRewardedAd(
        ssvOptions: AdService.buildRewardedSsvOptions(
          userId: userId,
          customData: 'account=${snapshot.accountId}&tier=free',
        ),
      ),
    );
  }

  void _handleWatchAd() {
    if (_isShowingAd) return;
    final snapshot = ref.read(aiCreditSnapshotProvider).asData?.value;
    final userId = _userIdFromSnapshot(snapshot);
    if (snapshot == null || userId == null || !snapshot.canEarnRewardedAdCredit) {
      return;
    }

    final t = AppLocalizations.of(context)!;
    final adService = ref.read(adServiceProvider);
    final ssvOptions = AdService.buildRewardedSsvOptions(
      userId: userId,
      customData: 'account=${snapshot.accountId}&tier=free',
    );

    var rewarded = false;
    setState(() => _isShowingAd = true);

    adService.showRewardedAd(
      userTier: snapshot.tier,
      ssvOptions: ssvOptions,
      onUserRewarded: (_) {
        rewarded = true;
        try {
          ref
              .read(kitchenMetricsTrackerProvider)
              .trackRewardedAdCompleted(
                placement: widget.compact ? 'compact_banner' : 'full_card',
                sparksGranted: AiCreditPolicy.rewardedAdCreditGrant,
              );
        } catch (_) {}
      },
      onAdDismissedOrFailed: () {
        if (!mounted) return;
        setState(() => _isShowingAd = false);
        if (rewarded) {
          SleraToast.success(
            context,
            t.rewardedAdVerifyingReward(AiCreditPolicy.rewardedAdCreditGrant),
          );
        } else {
          SleraToast.show(
            context,
            message: t.rewardedAdUnavailable,
            variant: SleraToastVariant.info,
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final adsEnabled = ref.watch(isFeatureEnabledProvider(AppFeature.ads));
    final adService = ref.watch(adServiceProvider);
    final snapshot = ref.watch(aiCreditSnapshotProvider).asData?.value;

    if (!adsEnabled ||
        !adService.isSupportedPlatform ||
        snapshot == null ||
        !snapshot.isSignedIn ||
        snapshot.tier != SubscriptionTier.free) {
      return const SizedBox.shrink();
    }

    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final cap = snapshot.rewardedAdsDailyCap;
    final remaining = snapshot.rewardedAdsRemainingToday;
    final monthlyCap = snapshot.rewardedAdsMonthlyCap;
    final monthlyCapReached = snapshot.isMonthlyRewardedCapReached;
    final canEarn = snapshot.canEarnRewardedAdCredit;

    final capReachedLabel = monthlyCapReached
        ? t.rewardedAdMonthlyCapReached(monthlyCap)
        : t.rewardedAdDailyCapReached(cap);

    final button = SleraButton.tonal(
      size: widget.compact ? SleraButtonSize.small : SleraButtonSize.regular,
      width: widget.fullWidth ? double.infinity : null,
      isLoading: _isShowingAd,
      icon: const AppIcon(
        AppIcons.video,
        size: AppIconSize.inline,
      ),
      label: canEarn
          ? t.rewardedAdEarnCreditsCta(AiCreditPolicy.rewardedAdCreditGrant)
          : capReachedLabel,
      onPressed: canEarn && !_isShowingAd ? _handleWatchAd : null,
    );

    if (widget.compact) {
      return button;
    }

    return Column(
      crossAxisAlignment: widget.fullWidth
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        const SizedBox(height: AppSpacing.xs),
        Text(
          canEarn
              ? '${t.rewardedAdRemainingToday(remaining, cap)} • ${t.rewardedAdOptInHint}'
              : capReachedLabel,
          style: AppTypography.caption1.copyWith(color: ext.textSecondary),
        ),
      ],
    );
  }
}

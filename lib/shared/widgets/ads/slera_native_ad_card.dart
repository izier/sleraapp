import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../core/feature_flags/app_features.dart';
import '../../../services/ads/ad_service.dart';
import '../../../services/feature_flags/feature_flag_service.dart';

/// Displays an editorial, theme-matched AdMob Native Ad card for eligible Free users.
///
/// Automatically collapses to zero space when `AppFeature.ads` is disabled for
/// the active user tier (Plus/Pro), on desktop/web platforms, or if native ad
/// loading fails.
class SleraNativeAdCard extends ConsumerStatefulWidget {
  const SleraNativeAdCard({
    super.key,
    this.compact = false,
    this.margin,
  });

  /// Uses [TemplateType.small] (~112dp) when `true` or [TemplateType.medium] (~340dp) when `false`.
  final bool compact;
  final EdgeInsetsGeometry? margin;

  @override
  ConsumerState<SleraNativeAdCard> createState() => _SleraNativeAdCardState();
}

class _SleraNativeAdCardState extends ConsumerState<SleraNativeAdCard> {
  NativeAd? _nativeAd;
  bool _isLoaded = false;
  bool _isLoading = false;
  Brightness? _loadedBrightness;
  bool _isDisposed = false;
  int _loadGeneration = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (_loadedBrightness != null && _loadedBrightness != brightness) {
      _disposeNativeAd();
    }
    _maybeLoadAd(brightness);
  }

  @override
  void didUpdateWidget(covariant SleraNativeAdCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.compact != widget.compact) {
      _disposeNativeAd();
      _maybeLoadAd(Theme.of(context).brightness);
    }
  }

  void _disposeNativeAd() {
    _loadGeneration++;
    _isLoading = false;
    _isLoaded = false;
    _nativeAd?.dispose();
    _nativeAd = null;
  }

  Future<void> _maybeLoadAd(Brightness brightness) async {
    if (_isDisposed || _isLoading || _nativeAd != null) return;
    if (!ref.read(isFeatureEnabledProvider(AppFeature.ads))) return;

    final adService = ref.read(adServiceProvider);
    if (!adService.isSupportedPlatform || adService.isSdkUnavailable) return;

    final generation = ++_loadGeneration;
    _isLoading = true;
    _loadedBrightness = brightness;

    try {
      await adService.initialize();
      if (!mounted ||
          _isDisposed ||
          generation != _loadGeneration ||
          !adService.isSdkAvailable ||
          !adService.canRequestAds) {
        _isLoading = false;
        return;
      }

      final unitId = adService.nativeAdUnitId;
      if (unitId == null) {
        _isLoading = false;
        return;
      }

      final ext = AppThemeExtension.of(context);
      final ad = NativeAd(
        adUnitId: unitId,
        request: const AdRequest(),
        nativeTemplateStyle: NativeTemplateStyle(
          templateType:
              widget.compact ? TemplateType.small : TemplateType.medium,
          mainBackgroundColor: ext.cardColor,
          cornerRadius: AppRadius.card,
          callToActionTextStyle: NativeTemplateTextStyle(
            textColor: AppColors.white,
            backgroundColor: AppColors.primary,
            style: NativeTemplateFontStyle.bold,
            size: 14,
          ),
          primaryTextStyle: NativeTemplateTextStyle(
            textColor: ext.textPrimary,
            backgroundColor: ext.cardColor,
            style: NativeTemplateFontStyle.bold,
            size: 15,
          ),
          secondaryTextStyle: NativeTemplateTextStyle(
            textColor: ext.textSecondary,
            backgroundColor: ext.cardColor,
            style: NativeTemplateFontStyle.normal,
            size: 13,
          ),
          tertiaryTextStyle: NativeTemplateTextStyle(
            textColor: ext.primaryText,
            backgroundColor: ext.tonalBg,
            style: NativeTemplateFontStyle.bold,
            size: 11,
          ),
        ),
        listener: NativeAdListener(
          onAdLoaded: (loadedAd) {
            _isLoading = false;
            if (!mounted ||
                _isDisposed ||
                generation != _loadGeneration ||
                !identical(loadedAd, _nativeAd)) {
              loadedAd.dispose();
              return;
            }
            setState(() => _isLoaded = true);
          },
          onAdFailedToLoad: (failedAd, _) {
            _isLoading = false;
            failedAd.dispose();
            if (identical(failedAd, _nativeAd)) {
              _nativeAd = null;
            }
            if (!mounted || _isDisposed || generation != _loadGeneration) {
              return;
            }
            setState(() => _isLoaded = false);
          },
        ),
      );

      _nativeAd = ad;
      await ad.load();
    } catch (_) {
      _isLoading = false;
      _nativeAd?.dispose();
      _nativeAd = null;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _disposeNativeAd();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showAds = ref.watch(isFeatureEnabledProvider(AppFeature.ads));
    if (!showAds) {
      return const SizedBox.shrink();
    }

    final ad = _nativeAd;
    if (!_isLoaded || ad == null) {
      return const SizedBox.shrink();
    }

    final ext = AppThemeExtension.of(context);
    return Padding(
      padding: widget.margin ?? EdgeInsets.zero,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ext.cardColor,
          borderRadius: AppRadius.cardRadius,
          border: Border.all(color: ext.borderHairline),
        ),
        child: ClipRRect(
          borderRadius: AppRadius.cardRadius,
          child: SizedBox(
            width: double.infinity,
            height: widget.compact ? 112 : 340,
            child: AdWidget(ad: ad),
          ),
        ),
      ),
    );
  }
}

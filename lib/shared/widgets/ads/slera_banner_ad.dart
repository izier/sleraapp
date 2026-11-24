import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/feature_flags/app_features.dart';
import '../../../services/ads/ad_service.dart';
import '../../../services/feature_flags/feature_flag_service.dart';

/// Displays an anchored adaptive AdMob banner for Free-tier users when
/// [AppFeature.ads] is enabled, collapsing to [SizedBox.shrink] otherwise.
class SleraBannerAd extends ConsumerStatefulWidget {
  const SleraBannerAd({
    super.key,
    this.margin = EdgeInsets.zero,
    this.placementKey,
  });

  final EdgeInsetsGeometry margin;
  final String? placementKey;

  @override
  ConsumerState<SleraBannerAd> createState() => _SleraBannerAdState();
}

class _SleraBannerAdState extends ConsumerState<SleraBannerAd> {
  BannerAd? _bannerAd;
  AdSize? _adSize;
  bool _isLoaded = false;
  int? _loadedWidth;
  int? _pendingWidth;
  int _loadGeneration = 0;

  @override
  void dispose() {
    _loadGeneration++;
    _bannerAd?.dispose();
    _bannerAd = null;
    super.dispose();
  }

  void _disposeCurrentAd() {
    _loadGeneration++;
    _bannerAd?.dispose();
    _bannerAd = null;
    _adSize = null;
    _isLoaded = false;
    _loadedWidth = null;
    _pendingWidth = null;
  }

  Future<void> _loadBannerForWidth(int width, AdService adService) async {
    if (width <= 0 || _pendingWidth == width) return;
    if (_loadedWidth == width && _bannerAd != null) return;

    final unitId = adService.bannerAdUnitId;
    if (!adService.isSupportedPlatform || unitId == null) return;

    _pendingWidth = width;
    final generation = ++_loadGeneration;

    try {
      await adService.initialize();
      if (!mounted ||
          generation != _loadGeneration ||
          !adService.isSdkAvailable) {
        if (mounted && generation == _loadGeneration) {
          _loadedWidth = width;
          _pendingWidth = null;
        }
        return;
      }

      AdSize? adaptiveSize;
      try {
        adaptiveSize = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(
          width,
        );
      } catch (_) {
        adaptiveSize = null;
      }
      if (!mounted || generation != _loadGeneration) return;

      final resolvedSize = adaptiveSize ?? AdSize.banner;
      final banner = BannerAd(
        adUnitId: unitId,
        size: resolvedSize,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (!mounted || generation != _loadGeneration) {
              ad.dispose();
              return;
            }
            setState(() {
              _bannerAd = ad as BannerAd;
              _adSize = resolvedSize;
              _isLoaded = true;
              _loadedWidth = width;
              _pendingWidth = null;
            });
          },
          onAdFailedToLoad: (ad, _) {
            ad.dispose();
            if (!mounted || generation != _loadGeneration) return;
            setState(() {
              _bannerAd = null;
              _adSize = null;
              _isLoaded = false;
              _loadedWidth = width;
              _pendingWidth = null;
            });
          },
        ),
      );

      _bannerAd?.dispose();
      _bannerAd = null;
      _isLoaded = false;

      await banner.load();
    } catch (_) {
      if (mounted && generation == _loadGeneration) {
        _pendingWidth = null;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final showAds = ref.watch(isFeatureEnabledProvider(AppFeature.ads));
    final adService = ref.watch(adServiceProvider);

    if (!showAds ||
        !adService.isSupportedPlatform ||
        adService.isSdkUnavailable ||
        adService.bannerAdUnitId == null) {
      if (_bannerAd != null || _isLoaded || _pendingWidth != null) {
        _disposeCurrentAd();
      }
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final rawWidth =
            constraints.hasBoundedWidth && constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
        final width = rawWidth.truncate();

        if (width > 0 && _loadedWidth != width && _pendingWidth != width) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            unawaited(_loadBannerForWidth(width, adService));
          });
        }

        final ad = _bannerAd;
        final size = _adSize;
        if (!_isLoaded || ad == null || size == null) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: widget.margin,
          child: Center(
            child: SizedBox(
              width: size.width.toDouble(),
              height: size.height.toDouble(),
              child: AdWidget(key: ObjectKey(ad), ad: ad),
            ),
          ),
        );
      },
    );
  }
}

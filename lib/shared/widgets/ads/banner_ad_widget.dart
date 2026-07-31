import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../services/ads/ad_service.dart';
import '../modals/app_paywall_sheet.dart';

class BannerAdWidget extends ConsumerStatefulWidget {
  const BannerAdWidget({super.key});

  @override
  ConsumerState<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends ConsumerState<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;
  late final int _sponsorIndex;

  final List<Map<String, String>> _sponsors = [
    {
      'title': 'Kecap Bango Pilihan Ibu',
      'desc': 'Cita rasa manis gurih alami dari kedelai hitam pilihan.',
      'action': 'Beli Sekarang',
      'image':
          'https://images.unsplash.com/photo-1596797038530-2c107229654b?w=200',
    },
    {
      'title': 'Sari Roti - Roti Tawar',
      'desc': 'Empuk, bergizi, dan lezat untuk sarapan keluarga Anda.',
      'action': 'Dapatkan Roti',
      'image':
          'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=200',
    },
    {
      'title': 'Slera Pro - Masak Tanpa Batas',
      'desc':
          'Unlock AI credits, unlimited shared kitchens, and translation features.',
      'action': 'Upgrade Now',
      'image':
          'https://images.unsplash.com/photo-1556910103-1c02745aae4d?w=200',
    },
  ];

  @override
  void initState() {
    super.initState();
    _sponsorIndex = Random().nextInt(_sponsors.length);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAdMobBanner();
    });
  }

  void _loadAdMobBanner() {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }

    final adService = ref.read(adServiceProvider);
    final user = ref.read(authStateProvider).value;

    if (!adService.shouldShowAds(user)) return;

    final adUnitId = adService.bannerAdUnitId;

    try {
      _bannerAd = BannerAd(
        adUnitId: adUnitId,
        request: const AdRequest(),
        size: AdSize.banner,
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (mounted) {
              setState(() {
                _isAdLoaded = true;
              });
            }
          },
          onAdFailedToLoad: (ad, err) {
            ad.dispose();
            if (mounted) {
              setState(() {
                _isAdLoaded = false;
                _bannerAd = null;
              });
            }
          },
        ),
      )..load();
    } catch (_) {
      _isAdLoaded = false;
      _bannerAd = null;
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final adService = ref.watch(adServiceProvider);

    // Ad-free experience for Plus and Pro subscribers
    if (!adService.shouldShowAds(user)) {
      return const SizedBox.shrink();
    }

    // Render AdMob banner if loaded successfully
    if (_isAdLoaded && _bannerAd != null) {
      final theme = Theme.of(context);
      return Container(
        margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
          borderRadius: AppRadius.cardRadius,
        ),
        alignment: Alignment.center,
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    }

    // Native Slera Sponsor Fallback Card
    final theme = Theme.of(context);
    final sponsor = _sponsors[_sponsorIndex];

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: AppRadius.cardRadius,
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Image.network(
                sponsor['image']!,
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 48,
                  height: 48,
                  color: theme.colorScheme.primaryContainer,
                  child: Icon(
                    Icons.star_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'SPONSORED',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          sponsor['title']!,
                          style: AppTypography.caption1Emphasized,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sponsor['desc']!,
                    style: AppTypography.caption2.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              onPressed: () {
                AppPaywallSheet.show(context, reason: 'ad_free');
              },
              child: Text(
                sponsor['action']!,
                style: AppTypography.caption1Emphasized.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

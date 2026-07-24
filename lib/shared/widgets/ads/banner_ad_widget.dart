import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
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
    _loadAdMobBanner();
  }

  void _loadAdMobBanner() {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }

    final adUnitId = defaultTargetPlatform == TargetPlatform.android
        ? 'ca-app-pub-3940256099942544/6300978111'
        : 'ca-app-pub-3940256099942544/2934735716';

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
    final tier = user?.subscriptionTier ?? SubscriptionTier.free;

    // Ad-free for plus and pro tiers
    if (tier == SubscriptionTier.plus || tier == SubscriptionTier.pro) {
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
        alignment: Alignment.center,
        width: double.infinity,
        height: _bannerAd!.size.height.toDouble(),
        decoration: BoxDecoration(
          borderRadius: AppRadius.cardRadius,
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.15),
            width: 0.5,
          ),
        ),
        child: ClipRRect(
          borderRadius: AppRadius.cardRadius,
          child: AdWidget(ad: _bannerAd!),
        ),
      );
    }

    // Fallback house sponsor banner
    final sponsor = _sponsors[_sponsorIndex];
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primaryContainer.withValues(alpha: 0.15),
            theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.2),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          // Sponsor image
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: AppRadius.cardRadius,
              image: DecorationImage(
                image: NetworkImage(sponsor['image']!),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Sponsor info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.15,
                        ),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: theme.colorScheme.primary,
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        'AD',
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 8,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        sponsor['title']!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption1Emphasized,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  sponsor['desc']!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption1.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          // Call to action
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(16),
            onPressed: () {
              AppPaywallSheet.show(context, reason: 'ad_free');
            },
            child: Text(
              sponsor['action']!,
              style: AppTypography.caption2Emphasized.copyWith(
                color: theme.colorScheme.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

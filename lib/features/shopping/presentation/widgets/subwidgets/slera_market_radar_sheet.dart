import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';
import 'package:slera/app/theme/tokens/app_radius.dart';
import 'package:slera/app/theme/tokens/app_spacing.dart';
import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/shopping/domain/entities/market_basket_trend.dart';
import 'package:slera/features/shopping/presentation/providers/market_trends_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/loading/apple_loading_indicator.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'food_intelligence_hub_sheet.dart';

class SleraMarketRadarSheet extends ConsumerWidget {
  const SleraMarketRadarSheet({super.key});

  static Future<void> show(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show(
      context: context,
      title: t.marketRadarTitle,
      useNavbarPadding: true,
      child: const SleraMarketRadarSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final personalization = ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();

    final basketAsync = ref.watch(regionalMarketBasketProvider('sembako'));

    return basketAsync.when(
      data: (trend) {
        final tradMarket = trend.storeComparison['traditional_market'];
        final supermarket = trend.storeComparison['supermarket'];
        final savingsPct = tradMarket?.savingsVsSupermarketPercent ?? 0.0;

        final regionLabel = trend.city?.isNotEmpty == true
            ? '${trend.city}, ${trend.region}'
            : (trend.region.isNotEmpty ? trend.region : 'Nasional');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
              // Region and subtitle header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.marketRadarSubtitle,
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.location_solid,
                              size: 13,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              regionLabel,
                              style: AppTypography.caption1Emphasized.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.12),
                      borderRadius: AppRadius.pillRadius,
                      border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Radar Live',
                          style: AppTypography.caption2.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Traditional vs Supermarket Price Spread Banner
              if (tradMarket != null && supermarket != null)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        theme.colorScheme.primary.withValues(alpha: 0.08),
                        AppColors.success.withValues(alpha: 0.08),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            CupertinoIcons.tag_fill,
                            size: 16,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              t.marketRadarTradVsSupermarket(
                                savingsPct.toStringAsFixed(1),
                              ),
                              style: AppTypography.caption1Emphasized.copyWith(
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: _StoreBasketCard(
                              storeType: 'Pasar Tradisional',
                              amount: tradMarket.basketCost,
                              currency: trend.currency,
                              personalization: personalization,
                              isCheaper: true,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _StoreBasketCard(
                              storeType: 'Supermarket',
                              amount: supermarket.basketCost,
                              currency: trend.currency,
                              personalization: personalization,
                              isCheaper: false,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),

              // Commodities section header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '9 Bahan Pokok (Sembako)',
                    style: AppTypography.subheadline.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    t.marketRadarCoverage(
                      trend.coveredItemCount,
                      trend.itemCount,
                    ),
                    style: AppTypography.caption2.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Data agregat anonim ${trend.totalSamples} kontribusi harga pasar aktual.',
                style: AppTypography.caption2.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Commodities list
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: trend.commodities.length,
                separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final item = trend.commodities[index];
                  return _CommodityCard(
                    item: item,
                    currency: trend.currency,
                    personalization: personalization,
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.pop(context);
                  FoodIntelligenceHubSheet.show(context);
                },
                icon: const Icon(CupertinoIcons.sparkles, size: 16),
                label: Text(t.foodIntelligenceOpenHub),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                ),
              ),
            ],
          );
        },
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.huge),
        child: Center(child: AppleSmallLoadingIndicator()),
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.huge),
        child: Center(
          child: Text(
            err.toString(),
            style: AppTypography.caption1.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ),
      ),
    );
  }
}

class _StoreBasketCard extends StatelessWidget {
  const _StoreBasketCard({
    required this.storeType,
    required this.amount,
    required this.currency,
    required this.personalization,
    required this.isCheaper,
  });

  final String storeType;
  final double amount;
  final String currency;
  final UserPersonalization personalization;
  final bool isCheaper;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: isCheaper
              ? AppColors.success.withValues(alpha: 0.4)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            storeType,
            style: AppTypography.caption2.copyWith(
              color: isCheaper ? AppColors.success : theme.colorScheme.onSurfaceVariant,
              fontWeight: isCheaper ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _formatCurrency(amount, currency, personalization),
            style: AppTypography.caption1Emphasized.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  String _formatCurrency(
    double amount,
    String currency,
    UserPersonalization p,
  ) {
    if (amount <= 0) return 'Rp 0';
    final resolved = currency.isEmpty ? p.currency : currency;
    final symbol = resolved == 'IDR'
        ? 'Rp'
        : (resolved == 'USD' ? '\$' : '$resolved ');
    return NumberFormat.currency(
      symbol: symbol,
      decimalDigits: amount % 1 == 0 ? 0 : 2,
      locale: resolved == 'IDR' ? 'id_ID' : 'en_US',
    ).format(amount);
  }
}

class _CommodityCard extends StatelessWidget {
  const _CommodityCard({
    required this.item,
    required this.currency,
    required this.personalization,
  });

  final CommodityTrendItem item;
  final String currency;
  final UserPersonalization personalization;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;
    final t = AppLocalizations.of(context)!;

    final Color trendColor;
    final IconData trendIcon;
    final String trendLabel;

    if (item.trend == 'rising') {
      trendColor = AppColors.error;
      trendIcon = CupertinoIcons.arrow_up_right;
      trendLabel = '+${item.trendDeltaPercent.toStringAsFixed(1)}%';
    } else if (item.trend == 'falling') {
      trendColor = AppColors.success;
      trendIcon = CupertinoIcons.arrow_down_right;
      trendLabel = '${item.trendDeltaPercent.toStringAsFixed(1)}%';
    } else {
      trendColor = theme.colorScheme.outline;
      trendIcon = CupertinoIcons.equal;
      trendLabel = t.trendStable;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.name,
                        style: AppTypography.subheadline.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '/${item.unit}',
                      style: AppTypography.caption2.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Rentang: ${_formatCurrency(item.minPrice, currency, personalization)} - ${_formatCurrency(item.maxPrice, currency, personalization)}',
                  style: AppTypography.caption2.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatCurrency(item.averagePrice, currency, personalization),
                style: AppTypography.subheadline.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: trendColor.withValues(alpha: 0.12),
                  borderRadius: AppRadius.pillRadius,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(trendIcon, size: 10, color: trendColor),
                    const SizedBox(width: 3),
                    Text(
                      trendLabel,
                      style: AppTypography.caption2Emphasized.copyWith(
                        color: trendColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatCurrency(
    double amount,
    String currency,
    UserPersonalization p,
  ) {
    if (amount <= 0) return 'Rp 0';
    final resolved = currency.isEmpty ? p.currency : currency;
    final symbol = resolved == 'IDR'
        ? 'Rp'
        : (resolved == 'USD' ? '\$' : '$resolved ');
    return NumberFormat.currency(
      symbol: symbol,
      decimalDigits: amount % 1 == 0 ? 0 : 2,
      locale: resolved == 'IDR' ? 'id_ID' : 'en_US',
    ).format(amount);
  }
}

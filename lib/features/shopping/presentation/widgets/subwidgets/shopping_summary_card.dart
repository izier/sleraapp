import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/shopping/domain/entities/regional_price_index.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/features/shopping/domain/services/price_trust_summary.dart';
import 'package:slera/features/shopping/domain/services/regional_price_index_service.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_price_estimate_provider.dart';
import 'package:slera/features/shopping/presentation/widgets/grocery_cart_export_sheet.dart';
import 'package:slera/features/shopping/presentation/widgets/subwidgets/slera_market_radar_sheet.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/feature_flags/feature_flag_service.dart';
import 'package:slera/shared/widgets/badges/slera_badge.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/gates/feature_gate.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';

class ShoppingSummaryCard extends ConsumerWidget {
  const ShoppingSummaryCard({super.key, required this.items});

  final List<ShoppingListItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remaining = items.where((item) => !item.isChecked).length;
    final done = items.length - remaining;
    final totalPrice = items.fold<double>(0, (double sum, item) {
      final qty = item.quantityValue > 0 ? item.quantityValue : 1.0;
      return sum + ((item.price ?? 0) * qty);
    });
    final tripEstimateAsync = ref.watch(shoppingTripPriceEstimateProvider);

    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final personalization = ref.watch(personalizationProvider).value;
    final formattedTotalPrice = formatShoppingCurrency(
      totalPrice,
      items.firstOrNull?.currency ?? '',
      personalization ?? UserPersonalization.empty(),
    );

    return SleraCard.tonal(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              _SummaryStat(
                icon: AppIcons.bag,
                count: items.length,
                label: t.shopping,
                color: ext.primaryText,
              ),
              const _SummaryVerticalDivider(),
              _SummaryStat(
                icon: AppIcons.shopping,
                count: remaining,
                label: t.shoppingStatusToBuy,
                color: ext.warningText,
              ),
              const _SummaryVerticalDivider(),
              _SummaryStat(
                icon: AppIcons.checkCircle,
                count: done,
                label: t.shoppingStatusBought,
                color: ext.successText,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Builder(
            builder: (context) {
              final showMarketRadar = ref.watch(
                isFeatureGloballyEnabledProvider(AppFeature.marketRadarTrends),
              );
              return Row(
                children: [
                  if (showMarketRadar) ...[
                    Expanded(
                      child: SleraButton.outlined(
                        size: SleraButtonSize.small,
                        width: double.infinity,
                        icon: AppIcon(
                          AppIcons.chartBar,
                          color: ext.primaryText,
                          size: AppIconSize.xs,
                        ),
                        label: t.marketRadarTitle,
                        onPressed: () => SleraMarketRadarSheet.show(context),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Expanded(
                    child: SleraButton.filled(
                      size: SleraButtonSize.small,
                      width: double.infinity,
                      icon: const AppIcon(
                        AppIcons.addToCart,
                        size: AppIconSize.xs,
                      ),
                      label: t.shoppingExportCart,
                      onPressed: () {
                        final uncompletedItems = items
                            .where((i) => !i.isChecked)
                            .toList();
                        if (uncompletedItems.isNotEmpty) {
                          GroceryCartExportSheet.show(
                            context,
                            uncompletedItems,
                          );
                        }
                      },
                    ),
                  ),
                ],
              );
            },
          ),

          if (totalPrice > 0 ||
              (tripEstimateAsync.asData?.value.estimatedItemCount ?? 0) >
                  0) ...[
            const SizedBox(height: AppSpacing.md),
            Divider(height: 1, color: ext.dividerColor),
            const SizedBox(height: AppSpacing.md),
            if (totalPrice > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    t.totalPrice,
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                  Text(
                    formattedTotalPrice,
                    style: AppTypography.headline.copyWith(
                      color: ext.priceColor,
                    ),
                  ),
                ],
              ),
            ],
            tripEstimateAsync.maybeWhen(
              data: (estimate) {
                final inferredItemCount =
                    estimate.indexedItemCount + estimate.generatedItemCount;
                if (inferredItemCount == 0) {
                  return const SizedBox.shrink();
                }
                final label =
                    estimate.indexedItemCount == 0 &&
                        estimate.generatedItemCount > 0
                    ? t.shoppingGeneratedNationalEstimate
                    : estimate.storeType == 'unknown'
                    ? t.shoppingRegionalEstimate
                    : t.shoppingPreferredStoreEstimate;
                final trustSummary = PriceTrustSummary.fromShoppingTrip(
                  estimate,
                );
                final trustLine = t.shoppingPriceTrustLine(
                  trustSummary.generatedCount,
                  trustSummary.indexedCount,
                  trustSummary.missingCount,
                  shoppingPriceTrustScope(estimate),
                  trustSummary.userConfirmedCount,
                );
                final minLabel = formatShoppingCurrency(
                  estimate.totalMin,
                  estimate.currency,
                  personalization ?? UserPersonalization.empty(),
                );
                final maxLabel = formatShoppingCurrency(
                  estimate.totalMax,
                  estimate.currency,
                  personalization ?? UserPersonalization.empty(),
                );
                final range = '$minLabel - $maxLabel';
                return Padding(
                  padding: EdgeInsets.only(
                    top: totalPrice > 0 ? AppSpacing.sm : 0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: AppTypography.caption1Emphasized
                                      .copyWith(color: ext.textSecondary),
                                ),
                                Text(
                                  '$inferredItemCount '
                                  '${t.shoppingEstimatedPriceCoverage}',
                                  style: AppTypography.caption2.copyWith(
                                    color: ext.textSecondary,
                                  ),
                                ),
                                Text(
                                  trustLine,
                                  style: AppTypography.caption2.copyWith(
                                    color: ext.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  formatShoppingCurrency(
                                    estimate.totalEstimated,
                                    estimate.currency,
                                    personalization ??
                                        UserPersonalization.empty(),
                                  ),
                                  style: AppTypography.headline.copyWith(
                                    color: ext.priceColor,
                                  ),
                                  textAlign: TextAlign.right,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${t.shoppingEstimatedRange}: $range',
                                  style: AppTypography.caption2.copyWith(
                                    color: ext.textSecondary,
                                  ),
                                  textAlign: TextAlign.right,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (estimate.hasBudgetWarning) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            AppIcon(
                              AppIcons.warning,
                              size: AppIconSize.xs,
                              color: ext.warningText,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                t.shoppingBudgetWatch,
                                style: AppTypography.caption2Emphasized
                                    .copyWith(color: ext.warningText),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (estimate.hasPrices) ...[
                        const SizedBox(height: AppSpacing.sm),
                        FeatureGate(
                          feature: AppFeature.storePriceComparison,
                          child: _StorePriceSpreadComparison(
                            estimate: estimate,
                            personalization: personalization,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.icon,
    required this.count,
    required this.label,
    required this.color,
  });

  final AppIconPair icon;
  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(icon, size: AppIconSize.inline, color: color),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '$count',
                style: AppTypography.headline.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            label,
            style: AppTypography.caption2.copyWith(color: ext.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _SummaryVerticalDivider extends StatelessWidget {
  const _SummaryVerticalDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      width: 1,
      color: AppThemeExtension.of(context).dividerColor,
    );
  }
}

final Map<String, NumberFormat> _shoppingCurrencyFormatCache = {};

String formatShoppingCurrency(
  num amount,
  String currency,
  UserPersonalization personalization,
) {
  final resolvedCurrency = currency.trim().isNotEmpty
      ? currency.trim().toUpperCase()
      : personalization.currency.trim().toUpperCase();
  final userCurrency = personalization.currency.trim().toUpperCase();
  if (resolvedCurrency.isEmpty || resolvedCurrency == userCurrency) {
    return personalization.currencyFormat.format(amount);
  }
  final symbolKey = resolvedCurrency == 'IDR'
      ? 'Rp'
      : (resolvedCurrency == 'USD' ? '\$' : '$resolvedCurrency ');
  final decimalDigits = amount % 1 == 0 ? 0 : 2;
  final locale = resolvedCurrency == 'IDR' ? 'id_ID' : 'en_US';
  final cacheKey = '$locale|$symbolKey|$decimalDigits';
  final formatter = _shoppingCurrencyFormatCache.putIfAbsent(
    cacheKey,
    () => NumberFormat.currency(
      symbol: symbolKey,
      decimalDigits: decimalDigits,
      locale: locale,
    ),
  );
  return formatter.format(amount);
}

String shoppingPriceTrustScope(ShoppingTripPriceEstimate estimate) {
  final city = estimate.city?.trim() ?? '';
  final region = estimate.region.trim();
  final currency = estimate.currency.trim().toUpperCase();
  final parts = [
    if (city.isNotEmpty) city,
    if (region.isNotEmpty) region,
    if (currency.isNotEmpty) currency,
  ];
  return parts.isEmpty ? 'local kitchen' : parts.join(' · ');
}

class _StorePriceSpreadComparison extends ConsumerWidget {
  const _StorePriceSpreadComparison({
    required this.estimate,
    required this.personalization,
  });

  final ShoppingTripPriceEstimate estimate;
  final UserPersonalization? personalization;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final userPers = personalization ?? UserPersonalization.empty();
    final showMarketRadar = ref.watch(
      isFeatureGloballyEnabledProvider(AppFeature.marketRadarTrends),
    );

    final pasarCost = estimate.totalMin > 0
        ? estimate.totalMin
        : estimate.totalEstimated * 0.85;
    final supermarketCost = estimate.totalMax > 0
        ? estimate.totalMax
        : estimate.totalEstimated * 1.15;
    final savingsPct = RegionalPriceIndexService.compareStoreSavings(
      referenceCost: supermarketCost,
      comparisonCost: pasarCost,
    );

    return SleraCard.outlined(
      onTap: showMarketRadar
          ? () => SleraMarketRadarSheet.show(context)
          : null,
      borderRadius: AppRadius.sm,
      padding: const EdgeInsets.all(AppSpacing.sm),
      color: ext.cardColor,
      borderColor: ext.borderHairline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      AppIcons.repost,
                      size: AppIconSize.xs,
                      color: ext.primaryText,
                    ),
                    const SizedBox(width: AppSpacing.xs6),
                    Flexible(
                      child: Text(
                        t.shoppingStorePriceSpread,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption1Emphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    AppIcon(
                      AppIcons.forward,
                      size: AppIconSize.micro,
                      color: ext.textSecondary,
                    ),
                  ],
                ),
              ),
              if (savingsPct > 0) ...[
                const SizedBox(width: AppSpacing.xs),
                SleraBadge(
                  label: t.shoppingSaveUpTo(savingsPct.toStringAsFixed(0)),
                  tone: SleraBadgeTone.success,
                  compact: true,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.marketRadarTradMarket,
                      style: AppTypography.caption2.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                    Text(
                      formatShoppingCurrency(
                        pasarCost,
                        estimate.currency,
                        userPers,
                      ),
                      style: AppTypography.footnoteEmphasized.copyWith(
                        color: ext.successText,
                      ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 24, color: ext.dividerColor),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.marketRadarSupermarket,
                      style: AppTypography.caption2.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                    Text(
                      formatShoppingCurrency(
                        supermarketCost,
                        estimate.currency,
                        userPers,
                      ),
                      style: AppTypography.footnoteEmphasized.copyWith(
                        color: ext.textPrimary,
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
}

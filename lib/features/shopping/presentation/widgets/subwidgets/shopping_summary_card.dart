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

    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final personalization = ref.watch(personalizationProvider).value;
    final formattedTotalPrice = formatShoppingCurrency(
      totalPrice,
      items.firstOrNull?.currency ?? '',
      personalization ?? UserPersonalization.empty(),
    );

    return SleraCard.tonal(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: theme.colorScheme.primary.withValues(alpha: 0.14),
      child: Column(
        children: [
          Row(
            children: [
              _SummaryStat(
                icon: AppIcons.bag,
                count: items.length,
                label: t.shopping,
                color: theme.colorScheme.primary,
              ),
              const _SummaryVerticalDivider(),
              _SummaryStat(
                icon: AppIcons.shopping,
                count: remaining,
                label: t.shoppingStatusToBuy,
                color: AppColors.warning,
              ),
              const _SummaryVerticalDivider(),
              _SummaryStat(
                icon: AppIcons.checkCircle,
                count: done,
                label: t.shoppingStatusBought,
                color: AppColors.success,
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
                          color: theme.colorScheme.primary,
                          size: AppIconSize.inline - 2,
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
                        color: AppColors.textOnPrimary,
                        size: AppIconSize.inline - 2,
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
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.md),
            if (totalPrice > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    t.totalPrice,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    formattedTotalPrice,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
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
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                Text(
                                  '$inferredItemCount '
                                  '${t.shoppingEstimatedPriceCoverage}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                Text(
                                  trustLine,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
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
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                  textAlign: TextAlign.right,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${t.shoppingEstimatedRange}: $range',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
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
                              size: AppIconSize.inline - 2,
                              color: AppThemeExtension.of(context).warningText,
                            ),
                            const SizedBox(width: AppSpacing.xxs * 2),
                            Expanded(
                              child: Text(
                                t.shoppingBudgetWatch,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppThemeExtension.of(
                                    context,
                                  ).warningText,
                                  fontWeight: FontWeight.w600,
                                ),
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
    final theme = Theme.of(context);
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
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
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
      color: Theme.of(
        context,
      ).colorScheme.onSurfaceVariant.withValues(alpha: 0.2),
    );
  }
}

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
  final symbol = resolvedCurrency == 'IDR'
      ? 'Rp'
      : (resolvedCurrency == 'USD' ? '\$' : resolvedCurrency);
  return NumberFormat.currency(
    symbol: symbol == resolvedCurrency ? '$symbol ' : symbol,
    decimalDigits: amount % 1 == 0 ? 0 : 2,
    locale: resolvedCurrency == 'IDR' ? 'id_ID' : 'en_US',
  ).format(amount);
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
    final theme = Theme.of(context);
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
      borderColor: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  AppIcon(
                    AppIcons.repost,
                    size: AppIconSize.inline - 2,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs6),
                  Text(
                    t.shoppingStorePriceSpread,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xxs * 2),
                  AppIcon(
                    AppIcons.forward,
                    size: AppIconSize.inline - 4,
                    color: AppThemeExtension.of(context).textSecondary,
                  ),
                ],
              ),
              if (savingsPct > 0)
                SleraBadge(
                  label: t.shoppingSaveUpTo(savingsPct.toStringAsFixed(0)),
                  tone: SleraBadgeTone.success,
                  compact: true,
                ),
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
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      formatShoppingCurrency(
                        pasarCost,
                        estimate.currency,
                        userPers,
                      ),
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppThemeExtension.of(context).successText,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 24,
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.marketRadarSupermarket,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      formatShoppingCurrency(
                        supermarketCost,
                        estimate.currency,
                        userPers,
                      ),
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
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

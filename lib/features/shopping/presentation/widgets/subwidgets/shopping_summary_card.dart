import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';
import 'package:slera/app/theme/tokens/app_radius.dart';
import 'package:slera/app/theme/tokens/app_spacing.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/shopping/domain/entities/regional_price_index.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/features/shopping/domain/services/price_trust_summary.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_price_estimate_provider.dart';
import 'package:slera/features/shopping/presentation/widgets/grocery_cart_export_sheet.dart';
import 'package:slera/l10n/app_localizations.dart';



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

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _SummaryStat(
                icon: CupertinoIcons.bag,
                count: items.length,
                label: t.shopping,
                color: theme.colorScheme.primary,
              ),
              const _SummaryVerticalDivider(),
              _SummaryStat(
                icon: CupertinoIcons.cart,
                count: remaining,
                label: t.shoppingStatusToBuy,
                color: AppColors.warning,
              ),
              const _SummaryVerticalDivider(),
              _SummaryStat(
                icon: CupertinoIcons.check_mark_circled,
                count: done,
                label: t.shoppingStatusBought,
                color: AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () {
              final uncompletedItems = items.where((i) => !i.isChecked).toList();
              if (uncompletedItems.isNotEmpty) {
                GroceryCartExportSheet.show(context, uncompletedItems);
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.cart_badge_plus, color: Colors.white, size: 16),
                  SizedBox(width: 6),
                  Text(
                    'Export to E-Commerce Cart',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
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
                            Icon(
                              CupertinoIcons.exclamationmark_triangle,
                              size: 14,
                              color: theme.colorScheme.tertiary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                t.shoppingBudgetWatch,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.tertiary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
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

  final IconData icon;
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
              Icon(icon, size: 16, color: color),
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

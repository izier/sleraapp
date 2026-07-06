import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../shopping/domain/entities/regional_price_index.dart';
import '../../../shopping/domain/services/regional_price_index_service.dart';
import '../../../shopping/domain/services/ingredient_cost_resolver.dart';
import '../providers/recipe_cost_provider.dart';

class IngredientTierBreakdown {
  const IngredientTierBreakdown({
    required this.ingredientId,
    required this.ingredientName,
    required this.quantityLabel,
    this.localPrice,
    this.domesticPrice,
    this.aiPrice,
    required this.currency,
    this.activeSource,
  });

  final String ingredientId;
  final String ingredientName;
  final String quantityLabel;
  final double? localPrice;
  final double? domesticPrice;
  final double? aiPrice;
  final String currency;
  final IngredientCostSource? activeSource;

  double? get activePrice {
    if (activeSource == null) return null;
    return switch (activeSource!) {
      IngredientCostSource.pantryLastPurchase ||
      IngredientCostSource.manualShopping ||
      IngredientCostSource.localIndex => localPrice,
      IngredientCostSource.regionalIndex => domesticPrice,
      IngredientCostSource.generatedNational => aiPrice,
    };
  }
}

final recipeCostTiersProvider =
    FutureProvider.family<List<IngredientTierBreakdown>, RecipeCostRequest>((
      ref,
      request,
    ) async {
      final firestore = FirebaseFirestore.instance;
      final recipe = request.recipe;
      final region = request.region;

      // 1. Get pantry lines
      final pantryLines = await ref.read(pantryLinesProvider.future);
      final personalization =
          ref.read(personalizationProvider).asData?.value ??
          UserPersonalization.empty();

      // Get active cost resolutions
      final activeCost = ref.read(recipeCostProvider(request));

      final result = <IngredientTierBreakdown>[];

      for (final ing in recipe.ingredients) {
        final ingredientId = ing.ingredientId?.trim().isNotEmpty == true
            ? ing.ingredientId!.trim()
            : PantryIngredientIds.localFromDisplayName(ing.name);

        final activeRes = activeCost.ingredientResolutions[ing.id];
        final activeSource = activeRes?.source;
        final currency = activeRes?.currency ?? activeCost.currency;

        // Look up Local (Pantry)
        final pantryLine = pantryLines.cast<PantryLine?>().firstWhere(
          (l) => l?.id == ingredientId,
          orElse: () => null,
        );
        double? localPrice =
            pantryLine != null &&
                pantryLine.lastPurchasePrice != null &&
                pantryLine.lastPurchasePrice! > 0
            ? pantryLine.lastPurchasePrice
            : null;

        // Scale pantry price if needed (e.g. from pantry line quantity to 1 unit)
        if (localPrice != null &&
            pantryLine != null &&
            pantryLine.quantityValue > 0) {
          final res = IngredientCostResolver.fromPantryLine(
            itemId: ing.id,
            itemName: ing.name,
            quantity: ing.quantity > 0 ? ing.quantity : 1,
            unit: ing.unit.isNotEmpty ? ing.unit : 'pcs',
            line: pantryLine,
          );
          localPrice = res?.estimatedPrice;
        }

        // Look up Local/Domestic Index
        final indexColl = firestore.collection('ingredient_price_index');
        final indexDocIds = RegionalPriceIndexService.candidateDocIds(
          ingredientId: ingredientId,
          region: region,
          city: personalization.city,
        );

        double? localIndexPrice;
        double? domesticPrice;

        try {
          for (final docId in indexDocIds) {
            final doc = await indexColl.doc(docId).get();
            if (!doc.exists) continue;

            final index = RegionalPriceIndex.fromMap(doc.id, doc.data()!);
            if (index.averagePrice <= 0) continue;

            final res = IngredientCostResolver.fromRegionalIndex(
              itemId: ing.id,
              itemName: ing.name,
              quantity: ing.quantity > 0 ? ing.quantity : 1,
              unit: ing.unit.isNotEmpty ? ing.unit : 'pcs',
              index: index,
            );

            if (res != null) {
              final isLocal =
                  (index.city?.trim().isNotEmpty ?? false) ||
                  (index.storeType.trim().isNotEmpty &&
                      index.storeType != 'unknown');
              if (isLocal) {
                localIndexPrice = res.estimatedPrice;
              } else {
                domesticPrice = res.estimatedPrice;
              }
            }
          }
        } catch (_) {}

        // Resolve final local price (prefer pantry over index)
        final finalLocalPrice = localPrice ?? localIndexPrice;

        // Look up AI Price
        double? aiPrice;
        if (activeSource == IngredientCostSource.generatedNational) {
          aiPrice = activeRes?.estimatedPrice;
        } else {
          // Check if we can find it in the sidecar or cache
          final sidecar = activeCost.totalCost > 0
              ? activeRes?.estimatedPrice
              : null;
          aiPrice = sidecar;
        }

        // Construct quantity label
        final quantityLabel = ing.quantity > 0
            ? '${ing.quantity % 1 == 0 ? ing.quantity.round() : ing.quantity} ${ing.unit}'
            : ing.unit;

        result.add(
          IngredientTierBreakdown(
            ingredientId: ingredientId,
            ingredientName: ing.name,
            quantityLabel: quantityLabel,
            localPrice: finalLocalPrice,
            domesticPrice: domesticPrice,
            aiPrice: aiPrice,
            currency: currency,
            activeSource: activeSource,
          ),
        );
      }

      return result;
    });

class RecipeCostTierBreakdownSheet extends ConsumerWidget {
  const RecipeCostTierBreakdownSheet({
    super.key,
    required this.recipe,
    required this.scale,
  });

  final Recipe recipe;
  final double scale;

  static Future<void> show(
    BuildContext context, {
    required Recipe recipe,
    required double scale,
  }) {
    final t = AppLocalizations.of(context)!;
    final rawTitle = t.totalEstimatedCost;
    final cleanTitle = rawTitle.endsWith(':')
        ? rawTitle.substring(0, rawTitle.length - 1)
        : rawTitle;

    return AppBottomSheet.show(
      context: context,
      title: cleanTitle,
      useNavbarPadding: true,
      child: RecipeCostTierBreakdownSheet(recipe: recipe, scale: scale),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();

    final costRequest = RecipeCostRequest.forRecipe(
      recipe,
      region: personalization.region,
      currency: personalization.currency,
    );

    final breakdownAsync = ref.watch(recipeCostTiersProvider(costRequest));

    return breakdownAsync.when(
      data: (breakdowns) {
        // Calculate breakdown totals
        var localTotal = 0.0;
        var domesticTotal = 0.0;
        var aiTotal = 0.0;
        final currency = breakdowns.firstOrNull?.currency ?? 'IDR';

        for (final b in breakdowns) {
          final price = b.activePrice;
          if (price == null || price <= 0) {
            continue;
          }
          final scaled = price * scale;
          switch (b.activeSource!) {
            case IngredientCostSource.pantryLastPurchase ||
                IngredientCostSource.manualShopping ||
                IngredientCostSource.localIndex:
              localTotal += scaled;
            case IngredientCostSource.regionalIndex:
              domesticTotal += scaled;
            case IngredientCostSource.generatedNational:
              aiTotal += scaled;
          }
        }

        final grandTotal = localTotal + domesticTotal + aiTotal;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Summary cards
              Row(
                children: [
                  Expanded(
                    child: _SummaryCard(
                      title: t.recipeCostSourcePantry,
                      amount: localTotal,
                      currency: currency,
                      personalization: personalization,
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _SummaryCard(
                      title: t.recipeCostSourceRegionalIndex,
                      amount: domesticTotal,
                      currency: currency,
                      personalization: personalization,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _SummaryCard(
                      title: t.recipeCostSourceGeneratedNational,
                      amount: aiTotal,
                      currency: currency,
                      personalization: personalization,
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Divider(color: theme.colorScheme.outlineVariant),
              const SizedBox(height: AppSpacing.md),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: breakdowns.length,
                separatorBuilder: (context, index) => Divider(
                  height: AppSpacing.lg,
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.4,
                  ),
                ),
                itemBuilder: (context, index) {
                  final b = breakdowns[index];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              b.ingredientName,
                              style: AppTypography.subheadline.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            b.quantityLabel,
                            style: AppTypography.caption1.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _TierRow(
                        tierName: t.recipeCostSourcePantry,
                        price: b.localPrice,
                        scale: scale,
                        currency: b.currency,
                        isActive:
                            b.activeSource ==
                                IngredientCostSource.pantryLastPurchase ||
                            b.activeSource ==
                                IngredientCostSource.manualShopping ||
                            b.activeSource == IngredientCostSource.localIndex,
                        activeColor: AppColors.success,
                        personalization: personalization,
                      ),
                      _TierRow(
                        tierName: t.recipeCostSourceRegionalIndex,
                        price: b.domesticPrice,
                        scale: scale,
                        currency: b.currency,
                        isActive:
                            b.activeSource ==
                            IngredientCostSource.regionalIndex,
                        activeColor: theme.colorScheme.primary,
                        personalization: personalization,
                      ),
                      _TierRow(
                        tierName: t.recipeCostSourceGeneratedNational,
                        price: b.aiPrice,
                        scale: scale,
                        currency: b.currency,
                        isActive:
                            b.activeSource ==
                            IngredientCostSource.generatedNational,
                        activeColor: theme.colorScheme.outline,
                        personalization: personalization,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              // Grand Total Card
              DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.15,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        t.totalEstimatedCost,
                        style: AppTypography.subheadline.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _formatCurrency(grandTotal, currency, personalization),
                        style: AppTypography.title3Emphasized.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.huge),
            ],
          ),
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
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ),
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

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.currency,
    required this.personalization,
    required this.color,
  });

  final String title;
  final double amount;
  final String currency;
  final UserPersonalization personalization;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.caption2.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _formatCurrency(amount, currency, personalization),
              style: AppTypography.caption1Emphasized.copyWith(
                color: theme.colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(
    double amount,
    String currency,
    UserPersonalization p,
  ) {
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

class _TierRow extends StatelessWidget {
  const _TierRow({
    required this.tierName,
    this.price,
    required this.scale,
    required this.currency,
    required this.isActive,
    required this.activeColor,
    required this.personalization,
  });

  final String tierName;
  final double? price;
  final double scale;
  final String currency;
  final bool isActive;
  final Color activeColor;
  final UserPersonalization personalization;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayPrice = price != null ? price! * scale : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isActive ? activeColor : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isActive
                        ? Colors.transparent
                        : theme.colorScheme.outlineVariant,
                    width: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                tierName,
                style: AppTypography.caption1.copyWith(
                  color: isActive
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              if (isActive) ...[
                const SizedBox(width: AppSpacing.xs),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: activeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4.0),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 4.0,
                      vertical: 1.0,
                    ),
                    child: Text(
                      'ACTIVE',
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          Text(
            price != null && price! > 0
                ? _formatCurrency(displayPrice, currency, personalization)
                : '-',
            style: AppTypography.caption1.copyWith(
              color: isActive
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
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

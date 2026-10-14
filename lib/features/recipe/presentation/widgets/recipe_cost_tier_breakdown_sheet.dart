import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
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
import 'catering_quotation_sheet.dart';
import 'ingredient_substitution_sheet.dart';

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
    this.placeRecommendations = const [],
  });

  final String ingredientId;
  final String ingredientName;
  final String quantityLabel;
  final double? localPrice;
  final double? domesticPrice;
  final double? aiPrice;
  final String currency;
  final IngredientCostSource? activeSource;
  final List<PlaceRecommendation> placeRecommendations;

  double? get activePrice {
    if (activeSource == null) return null;
    return switch (activeSource!) {
      IngredientCostSource.pantryLastPurchase ||
      IngredientCostSource.manualShopping ||
      IngredientCostSource.localIndex => localPrice,
      IngredientCostSource.proxyCommodityIndex ||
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
        List<PlaceRecommendation> placeRecommendations = const [];

        try {
          for (final docId in indexDocIds) {
            final doc = await indexColl.doc(docId).get();
            if (!doc.exists) continue;

            final index = RegionalPriceIndex.fromMap(doc.id, doc.data()!);
            if (index.averagePrice <= 0) continue;

            if (index.placeRecommendations.isNotEmpty &&
                placeRecommendations.isEmpty) {
              placeRecommendations = index.placeRecommendations;
            }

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
        } catch (e) {
          debugPrint('[RecipeCostTierBreakdown] Index resolution error: $e');
        }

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
            placeRecommendations: placeRecommendations,
          ),
        );
      }

      return result;
    });

class RecipeCostTierBreakdownSheet extends ConsumerStatefulWidget {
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
  ConsumerState<RecipeCostTierBreakdownSheet> createState() =>
      _RecipeCostTierBreakdownSheetState();
}

class _RecipeCostTierBreakdownSheetState
    extends ConsumerState<RecipeCostTierBreakdownSheet> {
  int _selectedTab = 0; // 0 = Detail Bahan, 1 = Simulasi HPP & Margin
  TextEditingController? _priceController;
  double? _customSellingPrice;

  @override
  void dispose() {
    _priceController?.dispose();
    super.dispose();
  }

  double _defaultSellingPrice(double cogs) {
    if (cogs <= 0) return 0;
    final raw = cogs / 0.30;
    if (raw >= 1000) {
      return (raw / 500).round() * 500.0;
    }
    return (raw * 100).round() / 100.0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();

    final costRequest = RecipeCostRequest.forRecipe(
      widget.recipe,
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
          final scaled = price * widget.scale;
          switch (b.activeSource!) {
            case IngredientCostSource.pantryLastPurchase ||
                IngredientCostSource.manualShopping ||
                IngredientCostSource.localIndex:
              localTotal += scaled;
            case IngredientCostSource.proxyCommodityIndex ||
                IngredientCostSource.regionalIndex:
              domesticTotal += scaled;
            case IngredientCostSource.generatedNational:
              aiTotal += scaled;
          }
        }

        final grandTotal = localTotal + domesticTotal + aiTotal;
        final scaledServings = (widget.recipe.servings * widget.scale)
            .round()
            .clamp(1, 99999);
        final cogsPerServing = scaledServings > 0
            ? (grandTotal / scaledServings)
            : 0.0;

        if (_priceController == null) {
          final initialPrice = _defaultSellingPrice(cogsPerServing);
          _customSellingPrice = initialPrice;
          _priceController = TextEditingController(
            text: initialPrice > 0 ? initialPrice.toStringAsFixed(0) : '',
          );
        }

        final currentSellingPrice =
            _customSellingPrice ?? _defaultSellingPrice(cogsPerServing);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Segmented Tab Selector
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              padding: const EdgeInsets.all(2.0),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                borderRadius: AppRadius.pillRadius,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedTab = 0),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: _selectedTab == 0
                              ? theme.colorScheme.surface
                              : AppColors.transparent,
                          borderRadius: AppRadius.pillRadius,
                          boxShadow: _selectedTab == 0
                              ? [
                                  BoxShadow(
                                    color: theme.shadowColor.withValues(
                                      alpha: 0.06,
                                    ),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          t.cogsIngredientsTab,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption1Emphasized.copyWith(
                            color: _selectedTab == 0
                                ? theme.colorScheme.onSurface
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedTab = 1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: _selectedTab == 1
                              ? theme.colorScheme.surface
                              : AppColors.transparent,
                          borderRadius: AppRadius.pillRadius,
                          boxShadow: _selectedTab == 1
                              ? [
                                  BoxShadow(
                                    color: theme.shadowColor.withValues(
                                      alpha: 0.06,
                                    ),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          t.cogsSimulatorTab,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption1Emphasized.copyWith(
                            color: _selectedTab == 1
                                ? theme.colorScheme.onSurface
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (_selectedTab == 0) ...[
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
                        scale: widget.scale,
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
                        scale: widget.scale,
                        currency: b.currency,
                        isActive:
                            b.activeSource ==
                                IngredientCostSource.proxyCommodityIndex ||
                            b.activeSource ==
                                IngredientCostSource.regionalIndex,
                        activeColor: theme.colorScheme.primary,
                        personalization: personalization,
                      ),
                      _TierRow(
                        tierName: t.recipeCostSourceGeneratedNational,
                        price: b.aiPrice,
                        scale: widget.scale,
                        currency: b.currency,
                        isActive:
                            b.activeSource ==
                            IngredientCostSource.generatedNational,
                        activeColor: theme.colorScheme.outline,
                        personalization: personalization,
                      ),
                      if (b.placeRecommendations.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: b.placeRecommendations.take(2).map((rec) {
                            final label = rec.tag.isNotEmpty
                                ? '${rec.tag}: ${rec.examples.isNotEmpty ? rec.examples.first : rec.storeType}'
                                : (rec.examples.isNotEmpty
                                      ? rec.examples.first
                                      : rec.storeType);
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.xs,
                                ),
                              ),
                              child: Text(
                                label,
                                style: AppTypography.caption2.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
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
            ] else ...[
              // Tab 1: COGS & Margin Simulator
              _CogsMarginSimulatorView(
                recipe: widget.recipe,
                cogsPerServing: cogsPerServing,
                sellingPrice: currentSellingPrice,
                scaledServings: scaledServings,
                grandTotal: grandTotal,
                currency: currency,
                scale: widget.scale,
                breakdowns: breakdowns,
                personalization: personalization,
                controller: _priceController!,
                onSellingPriceChanged: (val) {
                  setState(() {
                    _customSellingPrice = val;
                  });
                },
              ),
            ],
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
            style: AppTypography.body.copyWith(color: theme.colorScheme.error),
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

class _CogsMarginSimulatorView extends StatelessWidget {
  const _CogsMarginSimulatorView({
    required this.recipe,
    required this.cogsPerServing,
    required this.sellingPrice,
    required this.scaledServings,
    required this.grandTotal,
    required this.currency,
    required this.scale,
    required this.breakdowns,
    required this.personalization,
    required this.controller,
    required this.onSellingPriceChanged,
  });

  final Recipe recipe;
  final double cogsPerServing;
  final double sellingPrice;
  final int scaledServings;
  final double grandTotal;
  final String currency;
  final double scale;
  final List<IngredientTierBreakdown> breakdowns;
  final UserPersonalization personalization;
  final TextEditingController controller;
  final ValueChanged<double> onSellingPriceChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;
    final t = AppLocalizations.of(context)!;

    final foodCostPct = sellingPrice > 0
        ? (cogsPerServing / sellingPrice) * 100
        : 0.0;
    final grossProfitPerServing = sellingPrice - cogsPerServing;
    final grossMarginPct = sellingPrice > 0
        ? (grossProfitPerServing / sellingPrice) * 100
        : 0.0;
    final batchGrossProfit = grossProfitPerServing * scaledServings;

    // Health category
    final Color healthColor;
    final String healthLabel;
    if (foodCostPct <= 30.0) {
      healthColor = AppColors.success;
      healthLabel = t.healthyFoodCost;
    } else if (foodCostPct <= 35.0) {
      healthColor = AppColors.warning;
      healthLabel = t.standardFoodCost;
    } else {
      healthColor = AppColors.error;
      healthLabel = t.thinFoodCost;
    }

    // Pareto 80/20 Cost Drivers
    final sortedBreakdowns = List<IngredientTierBreakdown>.from(breakdowns)
      ..sort((a, b) {
        final aCost = (a.activePrice ?? 0.0) * scale;
        final bCost = (b.activePrice ?? 0.0) * scale;
        return bCost.compareTo(aCost);
      });

    final costDrivers = sortedBreakdowns.where((b) {
      final itemCost = (b.activePrice ?? 0.0) * scale;
      return itemCost > 0;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Selling Price Input Card
        DecoratedBox(
          decoration: BoxDecoration(
            color: appTheme.cardColor,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      t.sellingPricePerServing,
                      style: AppTypography.subheadline.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '$scaledServings porsi',
                      style: AppTypography.caption1.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        currency == 'IDR' ? 'Rp' : currency,
                        style: AppTypography.subheadline.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        keyboardType: TextInputType.number,
                        style: AppTypography.title3Emphasized,
                        decoration: InputDecoration(
                          hintText: '0',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.sm,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            borderSide: BorderSide(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            borderSide: BorderSide(
                              color: theme.colorScheme.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                        onChanged: (text) {
                          final val =
                              double.tryParse(
                                text.replaceAll(RegExp(r'[^0-9.]'), ''),
                              ) ??
                              0.0;
                          onSellingPriceChanged(val);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                // Target preset chips
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _PresetChip(
                      label: 'Target 25% (Premium)',
                      onTap: () {
                        if (cogsPerServing <= 0) return;
                        final price = _roundPrice(cogsPerServing / 0.25);
                        controller.text = price.toStringAsFixed(0);
                        onSellingPriceChanged(price);
                      },
                    ),
                    _PresetChip(
                      label: 'Target 30% (Ideal)',
                      onTap: () {
                        if (cogsPerServing <= 0) return;
                        final price = _roundPrice(cogsPerServing / 0.30);
                        controller.text = price.toStringAsFixed(0);
                        onSellingPriceChanged(price);
                      },
                    ),
                    _PresetChip(
                      label: 'Target 35% (Volume)',
                      onTap: () {
                        if (cogsPerServing <= 0) return;
                        final price = _roundPrice(cogsPerServing / 0.35);
                        controller.text = price.toStringAsFixed(0);
                        onSellingPriceChanged(price);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // 4 KPI Matrix Grid
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: t.costPerServing,
                value: _formatCurrency(
                  cogsPerServing,
                  currency,
                  personalization,
                ),
                subtitle: t.totalCostEstimate(
                  _formatCurrency(grandTotal, currency, personalization),
                ),
                indicatorColor: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _MetricCard(
                title: t.foodCostPercentage,
                value: '${foodCostPct.toStringAsFixed(1)}%',
                subtitle: healthLabel,
                indicatorColor: healthColor,
                isHighlight: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: t.grossProfitPerServing,
                value: _formatCurrency(
                  grossProfitPerServing > 0 ? grossProfitPerServing : 0,
                  currency,
                  personalization,
                ),
                subtitle: t.grossMarginPercent(
                  grossMarginPct.toStringAsFixed(1),
                ),
                indicatorColor: grossProfitPerServing > 0
                    ? AppColors.success
                    : AppColors.error,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _MetricCard(
                title: t.batchGrossProfit,
                value: _formatCurrency(
                  batchGrossProfit > 0 ? batchGrossProfit : 0,
                  currency,
                  personalization,
                ),
                subtitle: t.yieldServingsCount(scaledServings),
                indicatorColor: batchGrossProfit > 0
                    ? AppColors.success
                    : AppColors.error,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        // Pareto 80/20 Cost Drivers Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              t.costDriversTitle,
              style: AppTypography.subheadline.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${costDrivers.length} bahan',
              style: AppTypography.caption1.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Bahan berikut memiliki kontribusi biaya tertinggi. Negosiasi atau substitusi bahan ini berdampak paling besar pada margin.',
          style: AppTypography.caption2.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: costDrivers.length > 5 ? 5 : costDrivers.length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final b = costDrivers[index];
            final itemCost = (b.activePrice ?? 0.0) * scale;
            final sharePct = grandTotal > 0 ? (itemCost / grandTotal) : 0.0;

            return Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: appTheme.cardColor,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.5,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 10,
                              backgroundColor: index < 2
                                  ? theme.colorScheme.primary.withValues(
                                      alpha: 0.15,
                                    )
                                  : theme.colorScheme.surfaceContainerHighest,
                              child: Text(
                                '${index + 1}',
                                style: AppTypography.caption2Emphasized
                                    .copyWith(
                                      color: index < 2
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                b.ingredientName,
                                style: AppTypography.caption1Emphasized,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            _formatCurrency(
                              itemCost,
                              currency,
                              personalization,
                            ),
                            style: AppTypography.caption1Emphasized,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: index == 0
                                  ? theme.colorScheme.primary.withValues(
                                      alpha: 0.15,
                                    )
                                  : theme.colorScheme.surfaceContainerHighest,
                              borderRadius: AppRadius.pillRadius,
                            ),
                            child: Text(
                              '${(sharePct * 100).toStringAsFixed(1)}%',
                              style: AppTypography.caption2Emphasized.copyWith(
                                color: index == 0
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: sharePct.clamp(0.0, 1.0),
                      minHeight: 4,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        index == 0
                            ? theme.colorScheme.primary
                            : theme.colorScheme.primary.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      onTap: () => IngredientSubstitutionSheet.show(
                        context,
                        ingredientName: b.ingredientName,
                      ),
                      borderRadius: AppRadius.pillRadius,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.arrow_2_squarepath,
                              size: 11,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              t.costOptimizationTitle,
                              style: AppTypography.caption2Emphasized.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton.icon(
          onPressed: () => CateringQuotationSheet.show(
            context,
            recipeTitle: recipe.title,
            servings: scaledServings,
            sellingPricePerServing: sellingPrice,
            cogsPerServing: cogsPerServing,
            grandTotalCogs: grandTotal,
            currency: currency,
            personalization: personalization,
            topCostDrivers: costDrivers,
            scale: scale,
          ),
          icon: const Icon(CupertinoIcons.doc_text_fill, size: 16),
          label: Text(t.exportQuotationButton),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.huge),
      ],
    );
  }

  double _roundPrice(double price) {
    if (price >= 1000) {
      return (price / 500).round() * 500.0;
    }
    return (price * 100).round() / 100.0;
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

class _PresetChip extends StatelessWidget {
  const _PresetChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillRadius,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.6,
          ),
          borderRadius: AppRadius.pillRadius,
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption2.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.indicatorColor,
    this.isHighlight = false,
  });

  final String title;
  final String value;
  final String subtitle;
  final Color indicatorColor;
  final bool isHighlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isHighlight
              ? indicatorColor.withValues(alpha: 0.5)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: isHighlight ? 1.5 : 1.0,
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
                    color: indicatorColor,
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
              value,
              style: AppTypography.subheadline.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: AppTypography.caption2.copyWith(
                color: isHighlight
                    ? indicatorColor
                    : theme.colorScheme.onSurfaceVariant,
                fontWeight: isHighlight ? FontWeight.bold : FontWeight.normal,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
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
    final t = AppLocalizations.of(context)!;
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
                  color: isActive ? activeColor : AppColors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isActive
                        ? AppColors.transparent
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
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4.0,
                      vertical: 1.0,
                    ),
                    child: Text(
                      t.tierActiveBadge,
                      style: AppTypography.caption2Emphasized.copyWith(
                        fontSize: 8,
                        color: activeColor,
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

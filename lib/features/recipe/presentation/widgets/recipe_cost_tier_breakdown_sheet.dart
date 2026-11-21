import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/config/feature_flags.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../../recipe/domain/entities/ingredient.dart';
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

final recipeCostTiersProvider = FutureProvider.autoDispose
    .family<List<IngredientTierBreakdown>, RecipeCostRequest>((
      ref,
      request,
    ) async {
      final firestore = FirebaseFirestore.instance;
      final recipe = request.recipe;
      final region = request.region;

      // 1. Get pantry lines and pre-index by canonical ingredient ID
      final pantryLines = await ref.read(pantryLinesProvider.future);
      final pantryById = <String, PantryLine>{};
      for (final line in pantryLines) {
        pantryById.putIfAbsent(line.id, () => line);
      }
      final personalization =
          ref.read(personalizationProvider).asData?.value ??
          UserPersonalization.empty();

      // Get active cost resolutions
      final activeCost = ref.read(recipeCostProvider(request));

      // 2. Prepare per-ingredient metadata and batch-fetch unique price index docs
      final prepared = <({
        Ingredient ing,
        String ingredientId,
        List<String> indexDocIds,
      })>[];
      final uniqueIndexDocIds = <String>{};

      for (final ing in recipe.ingredients) {
        final ingredientId = PantryIngredientIds.canonicalize(
          ingredientId: ing.ingredientId,
          name: ing.name,
        );
        final indexDocIds = RegionalPriceIndexService.candidateDocIds(
          ingredientId: ingredientId,
          region: region,
          city: personalization.city,
        );
        prepared.add((
          ing: ing,
          ingredientId: ingredientId,
          indexDocIds: indexDocIds,
        ));
        for (final docId in indexDocIds) {
          if (docId.trim().isNotEmpty) {
            uniqueIndexDocIds.add(docId);
          }
        }
      }

      final indexDocsById = <String, Map<String, dynamic>>{};
      if (uniqueIndexDocIds.isNotEmpty) {
        final indexColl = firestore.collection('ingredient_price_index');
        final allDocIds = uniqueIndexDocIds.toList(growable: false);
        final chunks = <List<String>>[
          for (var i = 0; i < allDocIds.length; i += 30)
            allDocIds.sublist(
              i,
              (i + 30) < allDocIds.length ? (i + 30) : allDocIds.length,
            ),
        ];
        try {
          final snapshots = await Future.wait(
            chunks.map(
              (chunk) => indexColl
                  .where(FieldPath.documentId, whereIn: chunk)
                  .get(),
            ),
          );
          for (final snapshot in snapshots) {
            for (final doc in snapshot.docs) {
              indexDocsById[doc.id] = doc.data();
            }
          }
        } catch (e) {
          debugPrint('[RecipeCostTierBreakdown] Index resolution error: $e');
        }
      }

      final result = <IngredientTierBreakdown>[];

      for (final entry in prepared) {
        final ing = entry.ing;
        final ingredientId = entry.ingredientId;
        final indexDocIds = entry.indexDocIds;

        final activeRes = activeCost.ingredientResolutions[ing.id];
        final activeSource = activeRes?.source;
        final currency = activeRes?.currency ?? activeCost.currency;

        // Look up Local (Pantry)
        final pantryLine = pantryById[ingredientId];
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
        double? localIndexPrice;
        double? domesticPrice;
        List<PlaceRecommendation> placeRecommendations = const [];

        try {
          for (final docId in indexDocIds) {
            final data = indexDocsById[docId];
            if (data == null) continue;

            final index = RegionalPriceIndex.fromMap(docId, data);
            if (index.averagePrice <= 0) continue;

            if (index.placeRecommendations.isNotEmpty &&
                placeRecommendations.isEmpty) {
              placeRecommendations = index.placeRecommendations;
            }

            final requestedUnit = ing.unit.trim().isNotEmpty
                ? ing.unit.trim()
                : (ing.quantity <= 0 ? 'secukupnya' : 'pcs');
            final res = IngredientCostResolver.fromRegionalIndex(
              itemId: ing.id,
              itemName: ing.name,
              quantity: ing.quantity > 0 ? ing.quantity : 1,
              unit: requestedUnit,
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
    final ext = AppThemeExtension.of(context);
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
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: SleraTabBar<int>(
                selectedValue: _selectedTab,
                onChanged: (val) => setState(() => _selectedTab = val),
                items: [
                  SleraTabItem(value: 0, label: t.cogsIngredientsTab),
                  SleraTabItem(value: 1, label: t.cogsSimulatorTab),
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
                      color: ext.successText,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _SummaryCard(
                      title: t.recipeCostSourceRegionalIndex,
                      amount: domesticTotal,
                      currency: currency,
                      personalization: personalization,
                      color: ext.primaryText,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _SummaryCard(
                      title: t.recipeCostSourceGeneratedNational,
                      amount: aiTotal,
                      currency: currency,
                      personalization: personalization,
                      color: ext.aiText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Divider(height: 0.5, thickness: 0.5, color: ext.dividerColor),
              const SizedBox(height: AppSpacing.md),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: breakdowns.length,
                separatorBuilder: (context, index) => Divider(
                  height: AppSpacing.lg,
                  thickness: 0.5,
                  color: ext.dividerColor,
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
                              style: AppTypography.subheadlineEmphasized
                                  .copyWith(color: ext.textPrimary),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            b.quantityLabel,
                            style: AppTypography.caption1.copyWith(
                              color: ext.textSecondary,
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
                        activeColor: ext.successText,
                        activeTone: SleraBadgeTone.success,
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
                        activeColor: ext.primaryText,
                        activeTone: SleraBadgeTone.primary,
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
                        activeColor: ext.aiText,
                        activeTone: SleraBadgeTone.ai,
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
                            return SleraBadge(
                              label: label,
                              tone: SleraBadgeTone.neutral,
                              compact: true,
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
              SleraCard.tonal(
                borderRadius: AppRadius.md,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        t.totalEstimatedCost,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      _formatCurrency(grandTotal, currency, personalization),
                      style: AppTypography.title3Emphasized
                          .tabularFigures()
                          .copyWith(color: ext.primaryText),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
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
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: AppEmptyState.error(
          title: t.errorSomethingWentWrong,
          message: err.toString(),
        ),
      ),
    );
  }

  String _formatCurrency(
    double amount,
    String currency,
    UserPersonalization p,
  ) => _formatTierCurrency(amount, currency, p);
}

final Map<String, NumberFormat> _tierCurrencyFormatCache = {};

String _formatTierCurrency(
  double amount,
  String currency,
  UserPersonalization p, {
  bool zeroFallback = true,
}) {
  if (zeroFallback && amount <= 0) return 'Rp 0';
  final resolved = currency.isEmpty ? p.currency : currency;
  final symbol = resolved == 'IDR'
      ? 'Rp'
      : (resolved == 'USD' ? '\$' : '$resolved ');
  final decimalDigits = amount % 1 == 0 ? 0 : 2;
  final locale = resolved == 'IDR' ? 'id_ID' : 'en_US';
  final key = '$locale|$symbol|$decimalDigits';
  return _tierCurrencyFormatCache
      .putIfAbsent(
        key,
        () => NumberFormat.currency(
          symbol: symbol,
          decimalDigits: decimalDigits,
          locale: locale,
        ),
      )
      .format(amount);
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
    final ext = AppThemeExtension.of(context);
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
      healthColor = ext.successText;
      healthLabel = t.healthyFoodCost;
    } else if (foodCostPct <= 35.0) {
      healthColor = ext.warningText;
      healthLabel = t.standardFoodCost;
    } else {
      healthColor = ext.errorText;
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
        SleraCard.outlined(
          borderRadius: AppRadius.md,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      t.sellingPricePerServing,
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '$scaledServings porsi',
                    style: AppTypography.caption1.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: controller,
                keyboardType: TextInputType.number,
                hintText: '0',
                prefixText: currency == 'IDR' ? 'Rp ' : '$currency ',
                onChanged: (text) {
                  final val =
                      double.tryParse(
                        text.replaceAll(RegExp(r'[^0-9.]'), ''),
                      ) ??
                      0.0;
                  onSellingPriceChanged(val);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              // Target preset chips
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  SleraFilterChip(
                    label: 'Target 25% (Premium)',
                    selected: false,
                    onSelected: () {
                      if (cogsPerServing <= 0) return;
                      final price = _roundPrice(cogsPerServing / 0.25);
                      controller.text = price.toStringAsFixed(0);
                      onSellingPriceChanged(price);
                    },
                  ),
                  SleraFilterChip(
                    label: 'Target 30% (Ideal)',
                    selected: false,
                    onSelected: () {
                      if (cogsPerServing <= 0) return;
                      final price = _roundPrice(cogsPerServing / 0.30);
                      controller.text = price.toStringAsFixed(0);
                      onSellingPriceChanged(price);
                    },
                  ),
                  SleraFilterChip(
                    label: 'Target 35% (Volume)',
                    selected: false,
                    onSelected: () {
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
                indicatorColor: ext.textSecondary,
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
                    ? ext.successText
                    : ext.errorText,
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
                    ? ext.successText
                    : ext.errorText,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        // Pareto 80/20 Cost Drivers Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                t.costDriversTitle,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              t.costDriversCount(costDrivers.length),
              style: AppTypography.caption1.copyWith(color: ext.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          t.costDriversSubtitle,
          style: AppTypography.caption2.copyWith(color: ext.textSecondary),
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

            return SleraCard.outlined(
              padding: const EdgeInsets.all(AppSpacing.sm),
              borderRadius: AppRadius.md,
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
                                  ? ext.tonalBg
                                  : ext.surfaceAltColor,
                              child: Text(
                                '${index + 1}',
                                style: AppTypography.caption2Emphasized
                                    .tabularFigures()
                                    .copyWith(
                                      color: index < 2
                                          ? ext.primaryText
                                          : ext.textSecondary,
                                    ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                b.ingredientName,
                                style: AppTypography.caption1Emphasized
                                    .copyWith(color: ext.textPrimary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Row(
                        children: [
                          Text(
                            _formatCurrency(
                              itemCost,
                              currency,
                              personalization,
                            ),
                            style: AppTypography.caption1Emphasized
                                .tabularFigures()
                                .copyWith(color: ext.textPrimary),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          SleraBadge(
                            label: '${(sharePct * 100).toStringAsFixed(1)}%',
                            tone: index == 0
                                ? SleraBadgeTone.primary
                                : SleraBadgeTone.neutral,
                            compact: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ClipRRect(
                    borderRadius: AppRadius.xsRadius,
                    child: LinearProgressIndicator(
                      value: sharePct.clamp(0.0, 1.0),
                      minHeight: 4,
                      backgroundColor: ext.surfaceAltColor,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        index == 0
                            ? AppColors.primary
                            : AppColors.primary.withValues(alpha: 0.6),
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
                          horizontal: AppSpacing.xs,
                          vertical: AppSpacing.xxs,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon(
                              AppIcons.repost,
                              size: AppIconSize.micro,
                              color: ext.primaryText,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              t.costOptimizationTitle,
                              style: AppTypography.caption2Emphasized.copyWith(
                                color: ext.primaryText,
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
        if (FeatureFlags.enableB2BCatering) ...[
          const SizedBox(height: AppSpacing.lg),
          SleraButton.filled(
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
            icon: const AppIcon(
              AppIcons.docText,
              selected: true,
              size: AppIconSize.inline,
            ),
            label: t.exportQuotationButton,
            width: double.infinity,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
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
  ) => _formatTierCurrency(amount, currency, p);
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
    final ext = AppThemeExtension.of(context);

    return SleraCard.outlined(
      borderRadius: AppRadius.md,
      borderColor: isHighlight
          ? indicatorColor.withValues(alpha: 0.5)
          : ext.borderHairline,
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
                    color: ext.textSecondary,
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
            style: AppTypography.subheadlineEmphasized
                .tabularFigures()
                .copyWith(color: ext.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            style: AppTypography.caption2.copyWith(
              color: isHighlight ? indicatorColor : ext.textSecondary,
              fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w400,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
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
    final ext = AppThemeExtension.of(context);

    return SleraCard.outlined(
      borderRadius: AppRadius.md,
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
                    color: ext.textSecondary,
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
            style: AppTypography.caption1Emphasized
                .tabularFigures()
                .copyWith(color: ext.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  String _formatCurrency(
    double amount,
    String currency,
    UserPersonalization p,
  ) => _formatTierCurrency(amount, currency, p, zeroFallback: false);
}

class _TierRow extends StatelessWidget {
  const _TierRow({
    required this.tierName,
    this.price,
    required this.scale,
    required this.currency,
    required this.isActive,
    required this.activeColor,
    required this.activeTone,
    required this.personalization,
  });

  final String tierName;
  final double? price;
  final double scale;
  final String currency;
  final bool isActive;
  final Color activeColor;
  final SleraBadgeTone activeTone;
  final UserPersonalization personalization;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final displayPrice = price != null ? price! * scale : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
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
                          : ext.borderHairline,
                      width: 1.0,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    tierName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption1.copyWith(
                      color: isActive ? ext.textPrimary : ext.textSecondary,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
                if (isActive) ...[
                  const SizedBox(width: AppSpacing.xs),
                  SleraBadge(
                    label: t.tierActiveBadge,
                    tone: activeTone,
                    compact: true,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            price != null && price! > 0
                ? _formatCurrency(displayPrice, currency, personalization)
                : '-',
            style: AppTypography.caption1.tabularFigures().copyWith(
              color: isActive ? ext.textPrimary : ext.textSecondary,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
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
  ) => _formatTierCurrency(amount, currency, p, zeroFallback: false);
}

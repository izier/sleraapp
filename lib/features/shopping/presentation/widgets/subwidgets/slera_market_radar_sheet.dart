import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../app/theme/app_theme_extension.dart';
import '../../../../../app/theme/tokens/app_colors.dart';
import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_typography.dart';
import '../../../../../core/feature_flags/app_features.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../domain/entities/market_basket_trend.dart';
import '../../../domain/entities/regional_price_index.dart';
import '../../providers/market_trends_provider.dart';
import '../../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../search/domain/entities/search_history_entry.dart';
import '../../../../search/presentation/providers/search_history_provider.dart';
import '../../../../search/presentation/widgets/search_suggestions_view.dart';
import '../../../../../services/audio/sound_service.dart';
import '../../../../recipe/presentation/widgets/price_contribution_sheet.dart';

class SleraMarketRadarSheet extends ConsumerStatefulWidget {
  const SleraMarketRadarSheet({super.key});

  static Future<void> show(BuildContext context) async {
    if (!FeatureGate.checkContextOrPrompt(
      context,
      AppFeature.marketRadarTrends,
    )) {
      return;
    }
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show(
      context: context,
      title: t.marketRadarTitle,
      useNavbarPadding: true,
      child: const SleraMarketRadarSheet(),
    );
  }

  @override
  ConsumerState<SleraMarketRadarSheet> createState() =>
      _SleraMarketRadarSheetState();
}

class _SleraMarketRadarSheetState extends ConsumerState<SleraMarketRadarSheet> {
  int _selectedTabIndex = 0; // 0 = Indeks Komoditas, 1 = 9 Bahan Pokok
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  var _isSearchFocused = false;

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_onSearchFocusChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(soundServiceProvider).play(
            SleraSound.marketRadarDeal,
            haptic: SleraHaptic.light,
          );
    });
  }

  void _onSearchFocusChange() {
    if (mounted) {
      setState(() => _isSearchFocused = _searchFocusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_onSearchFocusChange);
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();

    final basketAsync = ref.watch(regionalMarketBasketProvider('sembako'));
    final currency = personalization.currency.isNotEmpty
        ? personalization.currency
        : 'IDR';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Mode Segmented Control: Indeks Komoditas vs 9 Bahan Pokok
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: CupertinoSlidingSegmentedControl<int>(
            groupValue: _selectedTabIndex,
            children: {
              0: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(CupertinoIcons.chart_bar_alt_fill, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      t.marketRadarCommodityTab,
                      style: AppTypography.caption1Emphasized,
                    ),
                  ],
                ),
              ),
              1: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(CupertinoIcons.cart_fill, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      t.marketRadarSembakoTab,
                      style: AppTypography.caption1Emphasized,
                    ),
                  ],
                ),
              ),
            },
            onValueChanged: (val) {
              if (val != null) setState(() => _selectedTabIndex = val);
            },
          ),
        ),

        if (_selectedTabIndex == 0)
          _buildCommodityDirectoryTab(theme, currency, personalization)
        else
          _buildSembakoBasketTab(theme, currency, personalization, basketAsync),
      ],
    );
  }

  // -------------------------------------------------------------
  // TAB 0: All Commodities Index Directory (Stock/Crypto Ticker)
  // -------------------------------------------------------------
  Widget _buildCommodityDirectoryTab(
    ThemeData theme,
    String currency,
    UserPersonalization personalization,
  ) {
    final allIndicesAsync = ref.watch(allRegionalPriceIndicesProvider);
    final topMovers = ref.watch(topMoversPriceIndexProvider);
    final filter = ref.watch(foodIndexFilterProvider);
    final filteredItems = ref.watch(filteredFoodIndexProvider);
    final t = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Movers Bar (Top spikes & drops)
        if (topMovers.isNotEmpty) ...[
          Row(
            children: [
              Icon(
                CupertinoIcons.flame_fill,
                size: 13,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 4),
              Text(
                t.marketRadarTopMovers,
                style: AppTypography.caption1Emphasized.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: topMovers.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
              itemBuilder: (context, idx) {
                final mover = topMovers[idx];
                final isRising = mover.priceTrend == 'rising';
                final moverColor =
                    isRising ? AppColors.error : AppColors.success;
                final deltaSign = isRising ? '+' : '';
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: moverColor.withValues(alpha: 0.1),
                    borderRadius: AppRadius.pillRadius,
                    border: Border.all(
                      color: moverColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        mover.ingredient,
                        style: AppTypography.caption2Emphasized.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$deltaSign${mover.priceTrendDeltaPercent}%',
                        style: AppTypography.caption2Emphasized.copyWith(
                          color: moverColor,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Search Bar
        AppSearchBar(
          controller: _searchController,
          focusNode: _searchFocusNode,
          hintText: t.marketRadarSearchHint,
          onChanged: (text) {
            ref.read(foodIndexFilterProvider.notifier).setSearch(text);
          },
          onSubmitted: (text) {
            final trimmed = text.trim();
            if (trimmed.isNotEmpty) {
              ref
                  .read(searchHistoryProvider(SearchScope.marketRadar).notifier)
                  .addQuery(trimmed);
            }
            _searchFocusNode.unfocus();
            setState(() => _isSearchFocused = false);
          },
          onClear: () {
            ref.read(foodIndexFilterProvider.notifier).setSearch('');
          },
        ),
        if (_isSearchFocused) ...[
          const SizedBox(height: AppSpacing.sm),
          SearchSuggestionsView(
            scope: SearchScope.marketRadar,
            query: _searchController.text,
            padding: EdgeInsets.zero,
            onSelect: (selected) {
              _searchController.text = selected;
              _searchFocusNode.unfocus();
              ref
                  .read(searchHistoryProvider(SearchScope.marketRadar).notifier)
                  .addQuery(selected);
              ref.read(foodIndexFilterProvider.notifier).setSearch(selected);
              setState(() => _isSearchFocused = false);
            },
          ),
        ],
        const SizedBox(height: AppSpacing.sm),

        // Category Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              _buildCategoryChip(t.marketRadarCatAll, 'all', filter.selectedCategory),
              const SizedBox(width: AppSpacing.xs),
              _buildCategoryChip(
                t.marketRadarCatStrategic,
                'strategic',
                filter.selectedCategory,
              ),
              const SizedBox(width: AppSpacing.xs),
              _buildCategoryChip(
                t.marketRadarCatProtein,
                'protein',
                filter.selectedCategory,
              ),
              const SizedBox(width: AppSpacing.xs),
              _buildCategoryChip(
                t.marketRadarCatProduce,
                'produce',
                filter.selectedCategory,
              ),
              const SizedBox(width: AppSpacing.xs),
              _buildCategoryChip(
                t.marketRadarCatPantry,
                'pantry',
                filter.selectedCategory,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Commodity Items List
        allIndicesAsync.when(
          data: (_) {
            if (filteredItems.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: AppEmptyState.searchEmpty(
                  icon: CupertinoIcons.chart_bar_alt_fill,
                  title: t.marketRadarEmptyCommodityTitle,
                  message: t.marketRadarEmptyCommodityMsg,
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredItems.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final item = filteredItems[index];
                return _RegionalPriceIndexCard(
                  item: item,
                  currency: currency,
                  personalization: personalization,
                );
              },
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.huge),
            child: Center(child: AppleSmallLoadingIndicator()),
          ),
          error: (err, _) => Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Text(
              t.marketRadarLoadFailed(err.toString()),
              style: AppTypography.footnote.copyWith(
                color: theme.colorScheme.error,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(String label, String key, String currentCategory) {
    final isSelected = key == currentCategory;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillRadius),
      labelStyle: AppTypography.caption1Emphasized.copyWith(
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
      ),
      onSelected: (val) {
        if (val) {
          ref.read(foodIndexFilterProvider.notifier).setCategory(key);
        }
      },
    );
  }

  // -------------------------------------------------------------
  // TAB 1: 9 Bahan Pokok & Store Spread
  // -------------------------------------------------------------
  Widget _buildSembakoBasketTab(
    ThemeData theme,
    String currency,
    UserPersonalization personalization,
    AsyncValue<MarketBasketTrend> basketAsync,
  ) {
    final t = AppLocalizations.of(context)!;

    return basketAsync.when(
      data: (trend) {
        if (trend.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: AppEmptyState.empty(
              icon: CupertinoIcons.cart_badge_plus,
              title: t.marketRadarEmptySembakoTitle,
              message: t.marketRadarEmptySembakoMsg,
            ),
          );
        }

        final tradMarket = trend.storeComparison['traditional_market'];
        final supermarket = trend.storeComparison['supermarket'];
        final savingsPct = tradMarket?.savingsVsSupermarketPercent ?? 0.0;

        final regionLabel = trend.city?.isNotEmpty == true
            ? '${trend.city}, ${trend.region}'
            : (trend.region.isNotEmpty ? trend.region : t.marketRadarNational);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Region Header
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
                    color: trend.isFromCache
                        ? theme.colorScheme.surfaceContainerHighest
                        : AppColors.success.withValues(alpha: 0.12),
                    borderRadius: AppRadius.pillRadius,
                    border: Border.all(
                      color: trend.isFromCache
                          ? theme.colorScheme.outlineVariant
                          : AppColors.success.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: trend.isFromCache
                              ? theme.colorScheme.onSurfaceVariant
                              : AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        trend.isFromCache
                            ? t.marketRadarOfflineBadge
                            : t.marketRadarLiveBadge,
                        style: AppTypography.caption2Emphasized.copyWith(
                          color: trend.isFromCache
                              ? theme.colorScheme.onSurfaceVariant
                              : AppColors.success,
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
                            storeType: t.marketRadarTradMarket,
                            amount: tradMarket.basketCost,
                            currency: trend.currency,
                            personalization: personalization,
                            isCheaper: true,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _StoreBasketCard(
                            storeType: t.marketRadarSupermarket,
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

            // Sembako Commodities section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  t.marketRadarSembakoSectionTitle,
                  style: AppTypography.subheadlineEmphasized,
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
            const SizedBox(height: AppSpacing.sm),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: trend.commodities.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final item = trend.commodities[index];
                return _CommodityCard(
                  item: item,
                  currency: trend.currency,
                  personalization: personalization,
                );
              },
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

// -------------------------------------------------------------
// Helper Card Widgets
// -------------------------------------------------------------
class _RegionalPriceIndexCard extends StatelessWidget {
  const _RegionalPriceIndexCard({
    required this.item,
    required this.currency,
    required this.personalization,
  });

  final RegionalPriceIndex item;
  final String currency;
  final UserPersonalization personalization;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;
    final t = AppLocalizations.of(context)!;
    final isRising = item.priceTrend == 'rising';
    final isFalling = item.priceTrend == 'falling';

    final trendColor = isRising
        ? AppColors.error
        : (isFalling ? AppColors.success : theme.colorScheme.onSurfaceVariant);

    final trendIcon = isRising
        ? CupertinoIcons.arrow_up_right
        : (isFalling
            ? CupertinoIcons.arrow_down_right
            : CupertinoIcons.minus);

    final trendLabel = isRising
        ? '+${item.priceTrendDeltaPercent}%'
        : (isFalling ? '${item.priceTrendDeltaPercent}%' : t.marketRadarStableBadge);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          PriceContributionSheet.show(context, item.ingredient, item.unit);
        },
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: appTheme.cardColor,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.25),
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
                        Text(
                          item.ingredient,
                          style: AppTypography.subheadlineEmphasized,
                        ),
                        if (item.isStrategic) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(AppRadius.xs),
                            ),
                            child: Text(
                              t.marketRadarStrategicBadge,
                              style: AppTypography.caption2Emphasized.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontSize: 9,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.marketRadarRangeLabel(
                        _formatCurrency(item.minPrice, currency, personalization),
                        _formatCurrency(item.maxPrice, currency, personalization),
                        item.unit,
                      ),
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
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                      const SizedBox(width: 4),
                      Icon(
                        CupertinoIcons.pencil_circle_fill,
                        size: 14,
                        color: theme.colorScheme.primary.withValues(alpha: 0.6),
                      ),
                    ],
                  ),
                ],
              ),
            ],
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
              ? AppColors.success.withValues(alpha: 0.5)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                storeType,
                style: AppTypography.caption2.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (isCheaper)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    AppLocalizations.of(context)!.marketRadarCheapestBadge,
                    style: AppTypography.caption2Emphasized.copyWith(
                      fontSize: 9,
                      color: AppColors.success,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _formatCurrency(amount, currency, personalization),
            style: AppTypography.subheadlineEmphasized.copyWith(
              color: isCheaper ? AppColors.success : theme.colorScheme.onSurface,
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
    final isRising = item.trend == 'rising';
    final isFalling = item.trend == 'falling';

    final trendColor = isRising
        ? AppColors.error
        : (isFalling ? AppColors.success : theme.colorScheme.onSurfaceVariant);

    final trendIcon = isRising
        ? CupertinoIcons.arrow_up_right
        : (isFalling
            ? CupertinoIcons.arrow_down_right
            : CupertinoIcons.minus);

    final trendLabel = isRising
        ? '+${item.trendDeltaPercent}%'
        : (isFalling ? '${item.trendDeltaPercent}%' : t.marketRadarStableBadge);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          PriceContributionSheet.show(context, item.name, item.unit);
        },
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: appTheme.cardColor,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.25),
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
                        Text(
                          item.name,
                          style: AppTypography.subheadlineEmphasized,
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
                      t.marketRadarRangeNoUnitLabel(
                        _formatCurrency(item.minPrice, currency, personalization),
                        _formatCurrency(item.maxPrice, currency, personalization),
                      ),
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
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                      const SizedBox(width: 4),
                      Icon(
                        CupertinoIcons.pencil_circle_fill,
                        size: 14,
                        color: theme.colorScheme.primary.withValues(alpha: 0.6),
                      ),
                    ],
                  ),
                ],
              ),
            ],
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
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/feature_flags/app_features.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../../shared/widgets/layout/slera_card.dart';
import '../../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../../shared/widgets/tabs/slera_tabs.dart';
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
      ref
          .read(soundServiceProvider)
          .play(SleraSound.marketRadarDeal, haptic: SleraHaptic.light);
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
    final ext = AppThemeExtension.of(context);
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
          child: SleraTabBar<int>(
            selectedValue: _selectedTabIndex,
            onChanged: (val) => setState(() => _selectedTabIndex = val),
            items: [
              SleraTabItem<int>(
                value: 0,
                label: t.marketRadarCommodityTab,
                iconPair: AppIcons.chartBar,
              ),
              SleraTabItem<int>(
                value: 1,
                label: t.marketRadarSembakoTab,
                iconPair: AppIcons.shopping,
              ),
            ],
          ),
        ),

        if (_selectedTabIndex == 0)
          _buildCommodityDirectoryTab(ext, currency, personalization)
        else
          _buildSembakoBasketTab(ext, currency, personalization, basketAsync),
      ],
    );
  }

  // -------------------------------------------------------------
  // TAB 0: All Commodities Index Directory (Stock/Crypto Ticker)
  // -------------------------------------------------------------
  Widget _buildCommodityDirectoryTab(
    AppThemeExtension ext,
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
              AppIcon(
                AppIcons.cook,
                selected: true,
                size: AppIconSize.xs,
                color: ext.primaryText,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                t.marketRadarTopMovers,
                style: AppTypography.caption1Emphasized.copyWith(
                  color: ext.textPrimary,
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
                final moverBg = isRising ? ext.errorBg : ext.successBg;
                final moverFg = isRising ? ext.errorText : ext.successText;
                final deltaSign = isRising ? '+' : '';
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: moverBg,
                    borderRadius: AppRadius.pillRadius,
                    border: Border.all(
                      color: moverFg.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        mover.ingredient,
                        style: AppTypography.caption2Emphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        '$deltaSign${mover.priceTrendDeltaPercent}%',
                        style: AppTypography.caption2Emphasized.copyWith(
                          color: moverFg,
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
              _buildCategoryChip(
                t.marketRadarCatAll,
                'all',
                filter.selectedCategory,
              ),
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
                  iconPair: AppIcons.chartBar,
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
            child: AppEmptyState.error(
              title: t.errorSomethingWentWrong,
              message: t.marketRadarLoadFailed(err.toString()),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(String label, String key, String currentCategory) {
    final isSelected = key == currentCategory;
    return SleraFilterChip(
      label: label,
      selected: isSelected,
      onSelected: () {
        if (!isSelected) {
          ref.read(foodIndexFilterProvider.notifier).setCategory(key);
        }
      },
    );
  }

  // -------------------------------------------------------------
  // TAB 1: 9 Bahan Pokok & Store Spread
  // -------------------------------------------------------------
  Widget _buildSembakoBasketTab(
    AppThemeExtension ext,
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
              iconPair: AppIcons.addToCart,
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
                          color: ext.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          AppIcon(
                            AppIcons.location,
                            selected: true,
                            size: AppIconSize.xs,
                            color: ext.primaryText,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              regionLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption1Emphasized.copyWith(
                                color: ext.primaryText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SleraBadge(
                  label: trend.isFromCache
                      ? t.marketRadarOfflineBadge
                      : t.marketRadarLiveBadge,
                  tone: trend.isFromCache
                      ? SleraBadgeTone.neutral
                      : SleraBadgeTone.success,
                  compact: true,
                  showBorder: true,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Traditional vs Supermarket Price Spread Banner
            if (tradMarket != null && supermarket != null)
              SleraCard.tonal(
                padding: const EdgeInsets.all(AppSpacing.md),
                borderRadius: AppRadius.md,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppIcon(
                          AppIcons.tag,
                          selected: true,
                          size: AppIconSize.inline,
                          color: ext.successText,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            t.marketRadarTradVsSupermarket(
                              savingsPct.toStringAsFixed(1),
                            ),
                            style: AppTypography.caption1Emphasized.copyWith(
                              color: ext.textPrimary,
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
                  style: AppTypography.subheadlineEmphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
                Text(
                  t.marketRadarCoverage(
                    trend.coveredItemCount,
                    trend.itemCount,
                  ),
                  style: AppTypography.caption2.copyWith(
                    color: ext.textSecondary,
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
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: AppEmptyState.error(
          title: t.errorSomethingWentWrong,
          message: err.toString(),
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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return SleraCard.outlined(
      onTap: () {
        PriceContributionSheet.show(context, item.ingredient, item.unit);
      },
      borderRadius: AppRadius.md,
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: ext.borderHairline,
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
                        item.ingredient,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                    ),
                    if (item.isStrategic) ...[
                      const SizedBox(width: AppSpacing.xs),
                      SleraBadge(
                        label: t.marketRadarStrategicBadge,
                        tone: SleraBadgeTone.primary,
                        compact: true,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  t.marketRadarRangeLabel(
                    _formatCurrency(item.minPrice, currency, personalization),
                    _formatCurrency(item.maxPrice, currency, personalization),
                    item.unit,
                  ),
                  style: AppTypography.caption2.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatCurrency(item.averagePrice, currency, personalization),
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              _MarketPriceTrendRow(
                trend: item.priceTrend,
                deltaPercent: item.priceTrendDeltaPercent,
                stableLabel: t.marketRadarStableBadge,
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
    final ext = AppThemeExtension.of(context);

    return SleraCard.elevated(
      padding: const EdgeInsets.all(AppSpacing.sm),
      borderRadius: AppRadius.sm,
      borderColor: isCheaper
          ? ext.successText.withValues(alpha: 0.45)
          : ext.borderHairline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  storeType,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption2.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ),
              if (isCheaper) ...[
                const SizedBox(width: AppSpacing.xs),
                SleraBadge(
                  label: AppLocalizations.of(context)!.marketRadarCheapestBadge,
                  tone: SleraBadgeTone.success,
                  compact: true,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _formatCurrency(amount, currency, personalization),
            style: AppTypography.subheadlineEmphasized.copyWith(
              color: isCheaper ? ext.successText : ext.textPrimary,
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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return SleraCard.outlined(
      onTap: () {
        PriceContributionSheet.show(context, item.name, item.unit);
      },
      borderRadius: AppRadius.md,
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: ext.borderHairline,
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '/${item.unit}',
                      style: AppTypography.caption2.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  t.marketRadarRangeNoUnitLabel(
                    _formatCurrency(item.minPrice, currency, personalization),
                    _formatCurrency(item.maxPrice, currency, personalization),
                  ),
                  style: AppTypography.caption2.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatCurrency(item.averagePrice, currency, personalization),
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              _MarketPriceTrendRow(
                trend: item.trend,
                deltaPercent: item.trendDeltaPercent,
                stableLabel: t.marketRadarStableBadge,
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

class _MarketPriceTrendRow extends StatelessWidget {
  const _MarketPriceTrendRow({
    required this.trend,
    required this.deltaPercent,
    required this.stableLabel,
  });

  final String trend;
  final num deltaPercent;
  final String stableLabel;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isRising = trend == 'rising';
    final isFalling = trend == 'falling';

    final tone = isRising
        ? SleraBadgeTone.error
        : (isFalling ? SleraBadgeTone.success : SleraBadgeTone.neutral);

    final trendIcon = isRising
        ? AppIcons.arrowUp
        : (isFalling ? AppIcons.arrowDown : AppIcons.remove);

    final trendLabel = isRising
        ? '+$deltaPercent%'
        : (isFalling ? '$deltaPercent%' : stableLabel);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SleraBadge(
          label: trendLabel,
          tone: tone,
          icon: trendIcon,
          compact: true,
        ),
        const SizedBox(width: AppSpacing.xs),
        AppIcon(
          AppIcons.edit,
          selected: true,
          size: AppIconSize.xs,
          color: ext.primaryText.withValues(alpha: 0.7),
        ),
      ],
    );
  }
}

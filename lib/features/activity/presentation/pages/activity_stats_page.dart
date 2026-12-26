import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/ds/slera_page_header.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/layout/slera_section_header.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../profile/presentation/widgets/kitchen_savings_card.dart';
import '../providers/activity_provider.dart';
import 'activity_page.dart';

final Map<String, DateFormat> _statsMonthFormatCache = {};
final Map<String, DateFormat> _statsMonthDayFormatCache = {};
final Map<String, NumberFormat> _statsCurrencyFormatCache = {};

class ActivityStatsPage extends ConsumerStatefulWidget {
  const ActivityStatsPage({super.key});

  @override
  ConsumerState<ActivityStatsPage> createState() => _ActivityStatsPageState();
}

class _ActivityStatsPageState extends ConsumerState<ActivityStatsPage> {
  late DateTime _selectedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
  }

  void _previousMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    });
  }

  void _jumpToCurrentMonth() {
    final now = DateTime.now();
    setState(() {
      _selectedMonth = DateTime(now.year, now.month);
    });
  }

  void _onMonthChanged(int month) {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, month);
    });
  }

  void _onYearChanged(int year) {
    setState(() {
      _selectedMonth = DateTime(year, _selectedMonth.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final authState = ref.watch(authStateProvider);
    if (authState.value == null) {
      if (authState.isLoading) {
        return const Scaffold(body: AppleLoadingView());
      }
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SleraSliverAppBar(
              leading: const SleraBackButton(),
              title: t.activityStatsTitle,
            ),
            AppEmptyState.empty(
              useSliver: true,
              isFullPage: true,
              iconPair: AppIcons.chartBar,
              title: t.guestActivityTitle,
              message: t.guestActivityDescription,
              action: SleraButton.filled(
                label: t.guestSignInAction,
                onPressed: () => context.push(RouteNames.auth),
              ),
            ),
          ],
        ),
      );
    }

    final locale = Localizations.localeOf(context).languageCode;
    final shoppingAsync = ref.watch(shoppingHistoryProvider);
    final cookingAsync = ref.watch(cookingHistoryProvider);
    final fallbackCurrency = ref.watch(
      personalizationProvider.select(
        (s) => (s.value ?? UserPersonalization.empty()).currency,
      ),
    );

    final now = DateTime.now();
    final isCurrentMonth =
        _selectedMonth.year == now.year && _selectedMonth.month == now.month;

    final bodySlivers = shoppingAsync.when<List<Widget>>(
      loading: () => const [AppleLoadingView(useSliver: true)],
      error: (e, _) => [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: AppEmptyState.error(
                title: t.errorSomethingWentWrong,
                message: e.toString(),
              ),
            ),
          ),
        ),
      ],
      data: (shopping) => cookingAsync.when<List<Widget>>(
        loading: () => const [AppleLoadingView(useSliver: true)],
        error: (e, _) => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                child: AppEmptyState.error(
                  title: t.errorSomethingWentWrong,
                  message: e.toString(),
                ),
              ),
            ),
          ),
        ],
        data: (cooking) {
          final stats = ActivityMonthlyStatsData.fromHistory(
            month: _selectedMonth,
            shopping: shopping,
            cooking: cooking,
            fallbackCurrency: fallbackCurrency,
          );

          // Filter history items for the current selected month
          final monthRange = ActivityMonthRange.forMonth(_selectedMonth);
          final monthlyCooking = _filterHistoryByMonth(cooking, monthRange);
          final monthlyShopping = _filterHistoryByMonth(shopping, monthRange);

          final hasAnyActivity =
              stats.shoppingSpend > 0 ||
              stats.cookingCost > 0 ||
              stats.cookingCount > 0 ||
              monthlyCooking.isNotEmpty ||
              monthlyShopping.isNotEmpty;

          final totalSpent = stats.shoppingSpend + stats.cookingCost;
          final shoppingPercentage = totalSpent > 0
              ? (stats.shoppingSpend / totalSpent)
              : 0.0;
          final cookingPercentage = totalSpent > 0
              ? (stats.cookingCost / totalSpent)
              : 0.0;

          final resolvedMinYear = now.year - 3 < _selectedMonth.year
              ? now.year - 3
              : _selectedMonth.year;
          final resolvedMaxYear = now.year + 1 > _selectedMonth.year
              ? now.year + 1
              : _selectedMonth.year;

          final screenWidth = MediaQuery.sizeOf(context).width;
          final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
            screenWidth,
            compactPadding: AppSpacing.screenPadding,
          );

          return [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                AppSpacing.md,
                sidePadding,
                AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
              ),
              sliver: SliverToBoxAdapter(
                child: AdaptiveContentWidth(
                  maxWidth: 840,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  // ───────── MONTH SELECTOR ─────────
                  Builder(
                    builder: (context) {
                      final monthFormatter = _statsMonthFormatCache.putIfAbsent(
                        locale,
                        () => DateFormat.MMMM(locale),
                      );
                      final selectedMonthLabel = monthFormatter.format(
                        DateTime(_selectedMonth.year, _selectedMonth.month, 1),
                      );
                      return SleraCard.filled(
                        borderRadius: AppRadius.md,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 36),
                          child: SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              runAlignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: _StatsDropdownPill<int>(
                                        title: locale == 'id'
                                            ? 'Pilih Bulan'
                                            : 'Select Month',
                                        value: _selectedMonth.month,
                                        selectedLabel: selectedMonthLabel,
                                        options: [
                                          for (int m = 1; m <= 12; m++)
                                            (
                                              value: m,
                                              label: monthFormatter.format(
                                                DateTime(
                                                  _selectedMonth.year,
                                                  m,
                                                  1,
                                                ),
                                              ),
                                            ),
                                        ],
                                        onChanged: _onMonthChanged,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    _StatsDropdownPill<int>(
                                      title: locale == 'id'
                                          ? 'Pilih Tahun'
                                          : 'Select Year',
                                      value: _selectedMonth.year,
                                      selectedLabel: '${_selectedMonth.year}',
                                      useTabularFigures: true,
                                      options: [
                                        for (
                                          int y = resolvedMinYear;
                                          y <= resolvedMaxYear;
                                          y++
                                        )
                                          (value: y, label: '$y'),
                                      ],
                                      onChanged: _onYearChanged,
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (!isCurrentMonth) ...[
                                      Material(
                                        color: AppColors.transparent,
                                        borderRadius: AppRadius.smRadius,
                                        child: InkWell(
                                          onTap: _jumpToCurrentMonth,
                                          borderRadius: AppRadius.smRadius,
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              minHeight: 36,
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: AppSpacing.sm,
                                                    vertical: AppSpacing.xs,
                                                  ),
                                              child: Center(
                                                child: Text(
                                                  t.todayAction,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppTypography
                                                      .subheadlineEmphasized
                                                      .copyWith(
                                                        color: ext.primaryText,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                    ],
                                    SleraIconButton.ghost(
                                      onPressed: _previousMonth,
                                      appIcon: AppIcons.back,
                                      tooltip: t.prevMonthTooltip,
                                      size: SleraIconButtonSize.small,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    SleraIconButton.ghost(
                                      onPressed: _nextMonth,
                                      appIcon: AppIcons.forward,
                                      tooltip: t.nextMonthTooltip,
                                      size: SleraIconButtonSize.small,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  KitchenSavingsCard(referenceMonth: _selectedMonth),
                  const SizedBox(height: AppSpacing.md),

                  if (!hasAnyActivity) ...[
                    const SizedBox(height: AppSpacing.xl),
                    AppEmptyState.empty(
                      iconPair: AppIcons.chartBar,
                      title: t.activityStatsNoData,
                    ),
                  ] else ...[
                    // ───────── KPI CARDS 2x2 ─────────
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _StatCard(
                              icon: AppIcons.shopping,
                              iconColor: ext.successText,
                              iconBg: ext.successBg,
                              label: t.activityStatsShoppingSpend,
                              value: _formatCurrency(
                                stats.shoppingSpend,
                                stats.currency,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _StatCard(
                              icon: AppIcons.cook,
                              iconColor: ext.warningText,
                              iconBg: ext.warningBg,
                              label: t.activityStatsCookingCost,
                              value: _formatCurrency(
                                stats.cookingCost,
                                stats.currency,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _StatCard(
                              icon: AppIcons.check,
                              iconColor: ext.primaryText,
                              iconBg: ext.tonalBg,
                              label: t.activityStatsCooked,
                              value: t.activityStatsCookedCount(
                                stats.cookingCount,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _StatCard(
                              icon: AppIcons.people,
                              iconColor: ext.aiText,
                              iconBg: ext.aiBg,
                              label: t.activityStatsAverageServing,
                              value: stats.averageCostPerServing > 0
                                  ? _formatCurrency(
                                      stats.averageCostPerServing,
                                      stats.currency,
                                    )
                                  : t.activityStatsNoPriceData,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Missing price badge
                    if (stats.missingPriceCount > 0) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                        ),
                        child: Text(
                          t.activityStatsMissingPrices(stats.missingPriceCount),
                          style: AppTypography.footnote.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: AppSpacing.lg),

                    // ───────── SPENDING BREAKDOWN BAR ─────────
                    if (totalSpent > 0) ...[
                      SleraSectionHeader(
                        title: t.activityStatsSpendingBreakdown,
                        dense: true,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SleraCard.elevated(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        borderRadius: AppRadius.card,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    t.totalMonthlyOutlay,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.subheadline.copyWith(
                                      color: ext.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Flexible(
                                  child: Text(
                                    _formatCurrency(totalSpent, stats.currency),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.headline.copyWith(
                                      color: ext.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ClipRRect(
                              borderRadius: AppRadius.smRadius,
                              child: SizedBox(
                                height: 10,
                                child: Row(
                                  children: [
                                    if (shoppingPercentage > 0)
                                      Flexible(
                                        flex: (shoppingPercentage * 100)
                                            .toInt()
                                            .clamp(1, 100),
                                        child: Container(
                                          color: ext.successText,
                                        ),
                                      ),
                                    if (cookingPercentage > 0)
                                      Flexible(
                                        flex: (cookingPercentage * 100)
                                            .toInt()
                                            .clamp(1, 100),
                                        child: Container(
                                          color: ext.warningText,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: AppSpacing.sm,
                                        height: AppSpacing.sm,
                                        decoration: BoxDecoration(
                                          color: ext.successText,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Flexible(
                                        child: Text(
                                          t.shoppingPercentageLabel(
                                            (shoppingPercentage * 100)
                                                .toStringAsFixed(0),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography
                                              .caption1Emphasized
                                              .copyWith(color: ext.textPrimary),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: AppSpacing.sm,
                                        height: AppSpacing.sm,
                                        decoration: BoxDecoration(
                                          color: ext.warningText,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Flexible(
                                        child: Text(
                                          t.cookingPercentageLabel(
                                            (cookingPercentage * 100)
                                                .toStringAsFixed(0),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography
                                              .caption1Emphasized
                                              .copyWith(color: ext.textPrimary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],

                    // ───────── COOKING HISTORY FOR MONTH ─────────
                    if (monthlyCooking.isNotEmpty) ...[
                      SleraGroupedSection(
                        header: t.activityStatsCookingHistory,
                        children: [
                          for (final item in monthlyCooking)
                            Builder(
                              builder: (context) {
                                final title =
                                    item['recipeTitle']?.toString() ?? 'Recipe';
                                final cost =
                                    (item['costTotal'] as num?)?.toDouble() ??
                                    0.0;
                                final servings =
                                    (item['costServings'] as num?)?.toInt() ??
                                    0;
                                final date = parseActivityHistoryDate(
                                  item['completedAt'],
                                );
                                final subtitleParts = [
                                  if (date != null)
                                    _statsMonthDayFormatCache
                                        .putIfAbsent(
                                          locale,
                                          () => DateFormat.MMMd(locale),
                                        )
                                        .format(date),
                                  if (servings > 0) '$servings servings',
                                ];
                                return SleraListTile(
                                  leadingIcon: AppIcons.cook,
                                  leadingTone: ext.warningText,
                                  title: title,
                                  subtitle: subtitleParts.isNotEmpty
                                      ? subtitleParts.join(' · ')
                                      : null,
                                  trailing: cost > 0
                                      ? Text(
                                          _formatCurrency(cost, stats.currency),
                                          style: AppTypography
                                              .subheadlineEmphasized
                                              .copyWith(color: ext.textPrimary),
                                        )
                                      : null,
                                );
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],

                    // ───────── SHOPPING HISTORY FOR MONTH ─────────
                    if (monthlyShopping.isNotEmpty) ...[
                      SleraGroupedSection(
                        header: t.activityStatsShoppingHistory,
                        children: [
                          for (final item in monthlyShopping)
                            Builder(
                              builder: (context) {
                                final store =
                                    item['storeName']?.toString() ??
                                    (locale == 'id' ? 'Belanja' : 'Grocery Run');
                                final cost = activityShoppingHistoryTotal(item);
                                final itemCount =
                                    (item['items'] as List?)?.length ?? 0;
                                final date = parseActivityHistoryDate(
                                  item['completedAt'],
                                );
                                final countLabel = locale == 'id'
                                    ? '$itemCount item'
                                    : '$itemCount ${itemCount == 1 ? 'item' : 'items'}';
                                final subtitleParts = [
                                  if (date != null)
                                    _statsMonthDayFormatCache
                                        .putIfAbsent(
                                          locale,
                                          () => DateFormat.yMMMd(locale),
                                        )
                                        .format(date),
                                  if (itemCount > 0) countLabel,
                                ];
                                return SleraListTile(
                                  leadingIcon: AppIcons.shopping,
                                  leadingTone: ext.successText,
                                  title: store,
                                  subtitle: subtitleParts.isNotEmpty
                                      ? subtitleParts.join(' · ')
                                      : null,
                                  trailing: cost > 0
                                      ? Text(
                                          _formatCurrency(cost, stats.currency),
                                          style: AppTypography
                                              .subheadlineEmphasized
                                              .copyWith(color: ext.textPrimary),
                                        )
                                      : null,
                                );
                              },
                            ),
                        ],
                      ),
                    ],
                  ],
                    ],
                  ),
                ),
              ),
            ),
          ];
        },
      ),
    );

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SleraSliverAppBar(
            leading: const SleraBackButton(),
            title: t.activityStatsTitle,
          ),
          ...bodySlivers,
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.value,
  });

  final AppIconPair icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return SleraCard.elevated(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderRadius: AppRadius.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: AppIcon(
              icon,
              selected: true,
              size: AppIconSize.control,
              color: iconColor,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption1.copyWith(color: ext.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: AppTypography.headline.copyWith(color: ext.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

List<Map<String, dynamic>> _filterHistoryByMonth(
  List<Map<String, dynamic>> items,
  ActivityMonthRange monthRange,
) {
  return [
    for (final item in items)
      if (_completedAtDate(item) case final date? when monthRange.contains(date))
        item,
  ];
}

DateTime? _completedAtDate(Map<String, dynamic> item) =>
    parseActivityHistoryDate(item['completedAt']);

String _formatCurrency(double amount, String currency) {
  final upper = currency.trim().toUpperCase();
  final symbol = upper == 'IDR' ? 'Rp' : (upper.isEmpty ? 'Rp' : '$upper ');
  if (amount <= 0) return '${symbol}0';
  final formatter = _statsCurrencyFormatCache.putIfAbsent(
    upper,
    () => NumberFormat.currency(
      locale: upper == 'IDR' ? 'id_ID' : 'en_US',
      symbol: symbol,
      decimalDigits: 0,
    ),
  );
  return formatter.format(amount).trim();
}

class _StatsDropdownPill<T> extends StatelessWidget {
  const _StatsDropdownPill({
    this.title,
    required this.value,
    required this.selectedLabel,
    required this.options,
    required this.onChanged,
    this.useTabularFigures = false,
  });

  final String? title;
  final T value;
  final String selectedLabel;
  final List<({T value, String label})> options;
  final ValueChanged<T> onChanged;
  final bool useTabularFigures;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return InkWell(
      borderRadius: AppRadius.smRadius,
      onTap: () {
        AppBottomSheet.showActionMenu(
          context: context,
          title: title,
          items: [
            for (final option in options)
              SleraActionSheetItem(
                title: option.label,
                appIcon: option.value == value ? AppIcons.checkCircle : null,
                selected: option.value == value,
                iconColor: option.value == value ? ext.primaryText : null,
                onTap: () => onChanged(option.value),
              ),
          ],
        );
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 36),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  selectedLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (useTabularFigures
                          ? AppTypography.subheadlineEmphasized.tabularFigures()
                          : AppTypography.subheadlineEmphasized)
                      .copyWith(color: ext.textPrimary),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AppIcon(
                AppIcons.chevronDown,
                size: AppIconSize.inline,
                color: ext.primaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

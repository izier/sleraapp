import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../providers/activity_provider.dart';
import 'activity_page.dart';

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
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final shoppingAsync = ref.watch(shoppingHistoryProvider);
    final cookingAsync = ref.watch(cookingHistoryProvider);
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();

    final isCurrentMonth =
        _selectedMonth.year == DateTime.now().year &&
        _selectedMonth.month == DateTime.now().month;

    return Scaffold(
      appBar: AppBar(
        leading: const SleraBackButton(),
        title: Text(t.activityStatsTitle),
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: theme.colorScheme.surface,
        elevation: 0,
        scrolledUnderElevation: 2.0,
      ),
      body: shoppingAsync.when(
        loading: () => const Center(child: AppleSmallLoadingIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (shopping) => cookingAsync.when(
          loading: () => const Center(child: AppleSmallLoadingIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
          data: (cooking) {
            final stats = ActivityMonthlyStatsData.fromHistory(
              month: _selectedMonth,
              shopping: shopping,
              cooking: cooking,
              fallbackCurrency: personalization.currency,
            );

            // Filter history items for the current selected month
            final monthRange = ActivityMonthRange.forMonth(_selectedMonth);
            final monthlyCooking = cooking.where((item) {
              final rawDate = item['completedAt'];
              DateTime? date;
              if (rawDate is DateTime) {
                date = rawDate;
              } else if (rawDate is String) {
                date = DateTime.tryParse(rawDate);
              }
              return date != null && monthRange.contains(date);
            }).toList();

            final monthlyShopping = shopping.where((item) {
              final rawDate = item['completedAt'];
              DateTime? date;
              if (rawDate is DateTime) {
                date = rawDate;
              } else if (rawDate is String) {
                date = DateTime.tryParse(rawDate);
              }
              return date != null && monthRange.contains(date);
            }).toList();

            final hasAnyActivity =
                stats.shoppingSpend > 0 ||
                stats.cookingCost > 0 ||
                stats.cookingCount > 0;

            final totalSpent = stats.shoppingSpend + stats.cookingCost;
            final shoppingPercentage = totalSpent > 0
                ? (stats.shoppingSpend / totalSpent)
                : 0.0;
            final cookingPercentage = totalSpent > 0
                ? (stats.cookingCost / totalSpent)
                : 0.0;

            final now = DateTime.now();
            final resolvedMinYear = now.year - 3 < _selectedMonth.year
                ? now.year - 3
                : _selectedMonth.year;
            final resolvedMaxYear = now.year + 1 > _selectedMonth.year
                ? now.year + 1
                : _selectedMonth.year;

            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                // ───────── MONTH SELECTOR ─────────
                SleraCard.filled(
                  borderRadius: AppRadius.md,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StatsDropdownPill<int>(
                            value: _selectedMonth.month,
                            items: [
                              for (int m = 1; m <= 12; m++)
                                DropdownMenuItem(
                                  value: m,
                                  child: Text(
                                    DateFormat.MMMM(locale).format(
                                      DateTime(_selectedMonth.year, m, 1),
                                    ),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                            onChanged: _onMonthChanged,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          _StatsDropdownPill<int>(
                            value: _selectedMonth.year,
                            items: [
                              for (
                                int y = resolvedMinYear;
                                y <= resolvedMaxYear;
                                y++
                              )
                                DropdownMenuItem(
                                  value: y,
                                  child: Text(
                                    '$y',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                            onChanged: _onYearChanged,
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isCurrentMonth) ...[
                            SleraButton.ghost(
                              label: t.todayAction,
                              size: SleraButtonSize.small,
                              onPressed: _jumpToCurrentMonth,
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
                const SizedBox(height: AppSpacing.md),

                if (!hasAnyActivity) ...[
                  const SizedBox(height: AppSpacing.xl),
                  AppEmptyState.empty(
                    iconPair: AppIcons.chartBar,
                    title: t.activityStatsNoData,
                  ),
                ] else ...[
                  // ───────── KPI CARDS 2x2 ─────────
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: AppIcons.shopping,
                          iconColor: AppColors.success,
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
                          iconColor: AppColors.warning,
                          label: t.activityStatsCookingCost,
                          value: _formatCurrency(
                            stats.cookingCost,
                            stats.currency,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: AppIcons.check,
                          iconColor: theme.colorScheme.primary,
                          label: t.activityStatsCooked,
                          value: t.activityStatsCookedCount(stats.cookingCount),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _StatCard(
                          icon: AppIcons.people,
                          iconColor: theme.colorScheme.tertiary,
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
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: AppSpacing.lg),

                  // ───────── SPENDING BREAKDOWN BAR ─────────
                  if (totalSpent > 0) ...[
                    Text(
                      t.activityStatsSpendingBreakdown,
                      style: AppTypography.headline,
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
                              Text(
                                t.totalMonthlyOutlay,
                                style: AppTypography.subheadline.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                _formatCurrency(totalSpent, stats.currency),
                                style: AppTypography.headline.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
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
                                        color: AppColors.success,
                                      ),
                                    ),
                                  if (cookingPercentage > 0)
                                    Flexible(
                                      flex: (cookingPercentage * 100)
                                          .toInt()
                                          .clamp(1, 100),
                                      child: Container(
                                        color: AppColors.warning,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: const BoxDecoration(
                                      color: AppColors.success,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    t.shoppingPercentageLabel(
                                      (shoppingPercentage * 100)
                                          .toStringAsFixed(0),
                                    ),
                                    style: AppTypography.caption1Emphasized,
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: const BoxDecoration(
                                      color: AppColors.warning,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    t.cookingPercentageLabel(
                                      (cookingPercentage * 100).toStringAsFixed(
                                        0,
                                      ),
                                    ),
                                    style: AppTypography.caption1Emphasized,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],

                  // ───────── COOKING HISTORY FOR MONTH ─────────
                  if (monthlyCooking.isNotEmpty) ...[
                    Text(
                      t.activityStatsCookingHistory,
                      style: AppTypography.headline,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ...monthlyCooking.map((item) {
                      final title = item['recipeTitle']?.toString() ?? 'Recipe';
                      final cost =
                          (item['costTotal'] as num?)?.toDouble() ?? 0.0;
                      final servings =
                          (item['costServings'] as num?)?.toInt() ?? 0;
                      final rawDate = item['completedAt'];
                      final date = rawDate is DateTime
                          ? rawDate
                          : (rawDate is String
                                ? DateTime.tryParse(rawDate)
                                : null);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: SleraCard.elevated(
                          padding: EdgeInsets.zero,
                          borderRadius: AppRadius.card,
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: AppColors.warning.withValues(
                                  alpha: 0.15,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const AppIcon(
                                AppIcons.cook,
                                selected: true,
                                color: AppColors.warning,
                                size: AppIconSize.control,
                              ),
                            ),
                            title: Text(title, style: AppTypography.headline),
                            subtitle: Text(
                              [
                                if (date != null)
                                  DateFormat.MMMd(locale).format(date),
                                if (servings > 0) '$servings servings',
                              ].join(' · '),
                              style: AppTypography.caption1.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            trailing: cost > 0
                                ? Text(
                                    _formatCurrency(cost, stats.currency),
                                    style: AppTypography.subheadlineEmphasized,
                                  )
                                : null,
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // ───────── SHOPPING HISTORY FOR MONTH ─────────
                  if (monthlyShopping.isNotEmpty) ...[
                    Text(
                      t.activityStatsShoppingHistory,
                      style: AppTypography.headline,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ...monthlyShopping.map((item) {
                      final store =
                          item['storeName']?.toString() ?? 'Grocery Run';
                      final cost =
                          (item['costTotal'] as num?)?.toDouble() ?? 0.0;
                      final itemCount = (item['items'] as List?)?.length ?? 0;
                      final rawDate = item['completedAt'];
                      final date = rawDate is DateTime
                          ? rawDate
                          : (rawDate is String
                                ? DateTime.tryParse(rawDate)
                                : null);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: SleraCard.elevated(
                          padding: EdgeInsets.zero,
                          borderRadius: AppRadius.card,
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(
                                  alpha: 0.15,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const AppIcon(
                                AppIcons.shopping,
                                selected: true,
                                color: AppColors.success,
                                size: AppIconSize.control,
                              ),
                            ),
                            title: Text(store, style: AppTypography.headline),
                            subtitle: Text(
                              [
                                if (date != null)
                                  DateFormat.MMMd(locale).format(date),
                                if (itemCount > 0) '$itemCount items',
                              ].join(' · '),
                              style: AppTypography.caption1.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            trailing: cost > 0
                                ? Text(
                                    _formatCurrency(cost, stats.currency),
                                    style: AppTypography.subheadlineEmphasized,
                                  )
                                : null,
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final AppIconPair icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SleraCard.elevated(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderRadius: AppRadius.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption1.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.headline.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

String _formatCurrency(double amount, String currency) {
  if (amount <= 0) return '0 $currency';
  final formatter = NumberFormat.currency(
    symbol: currency == 'IDR' ? 'Rp ' : '$currency ',
    decimalDigits: 0,
  );
  return formatter.format(amount).trim();
}

class _StatsDropdownPill<T> extends StatelessWidget {
  const _StatsDropdownPill({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        value: value,
        items: items,
        onChanged: (val) {
          if (val != null) onChanged(val);
        },
        isDense: true,
        icon: Padding(
          padding: const EdgeInsets.only(left: 4),
          child: AppIcon(
            AppIcons.chevronDown,
            size: AppIconSize.inline,
            color: theme.colorScheme.primary,
          ),
        ),
        dropdownColor: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.md),
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/culinary_quantity_formatter.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';

import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../providers/latest_recipe_note_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';
import '../../domain/services/activity_calendar_builder.dart';
import '../providers/activity_provider.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import 'package:go_router/go_router.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../../meal_planning/presentation/widgets/meal_plan_scheduling_sheet.dart';

import '../../../recipe/domain/entities/recipe.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../chat/presentation/widgets/share_to_chat_sheet.dart';

bool activityUsesSplitWorkspaceForWidth(double width) {
  return SleraBreakpoints.supportsTwoPane(width);
}

class ActivityPage extends ConsumerStatefulWidget {
  const ActivityPage({super.key});

  @override
  ConsumerState<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends ConsumerState<ActivityPage> {
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final useSplitWorkspace = activityUsesSplitWorkspaceForWidth(width);

    if (useSplitWorkspace) {
      final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(width);
      return Scaffold(
        appBar: AppBar(
          title: Text(t.activity),
          backgroundColor: theme.scaffoldBackgroundColor,
          surfaceTintColor: AppColors.transparent,
          actions: [
            IconButton(
              icon: const Icon(CupertinoIcons.chart_bar_alt_fill),
              tooltip: t.activityStatsTitle,
              onPressed: () => context.push(RouteNames.activityStats),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              sidePadding,
              AppSpacing.md,
              sidePadding,
              AppSpacing.md,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _ActivityWorkspacePane(
                    title: t.activity,
                    child: const _ActivityCalendar(primary: false),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: VerticalDivider(
                    width: 1,
                    color: theme.dividerColor.withValues(alpha: 0.45),
                  ),
                ),
                Expanded(
                  child: _ActivityWorkspacePane(
                    title: t.unscheduledShelf,
                    child: const _UnscheduledPlanShelf(
                      showHeader: false,
                      scrollable: true,
                      primary: false,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar.large(
            title: Text(t.activity),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: AppColors.transparent,
            actions: [
              IconButton(
                icon: const Icon(CupertinoIcons.chart_bar_alt_fill),
                tooltip: t.activityStatsTitle,
                onPressed: () => context.push(RouteNames.activityStats),
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
          ),
        ],
        body: const _ActivityCalendar(primary: true),
      ),
    );
  }
}

class _ActivityWorkspacePane extends StatelessWidget {
  const _ActivityWorkspacePane({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(child: ClipRect(child: child)),
      ],
    );
  }
}

class _ActivityCalendar extends ConsumerStatefulWidget {
  const _ActivityCalendar({this.primary});

  final bool? primary;

  @override
  ConsumerState<_ActivityCalendar> createState() => _ActivityCalendarState();
}

class _ActivityCalendarState extends ConsumerState<_ActivityCalendar> {
  late DateTime _visibleMonth;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selectedDay = ActivityCalendarBuilder.dayKey(now);
  }

  @override
  Widget build(BuildContext context) {
    final shoppingAsync = ref.watch(shoppingHistoryProvider);
    final cookingAsync = ref.watch(cookingHistoryProvider);
    final plansAsync = ref.watch(cookingPlansProvider);
    final cookingState = ref.watch(cookingProvider);
    final t = AppLocalizations.of(context)!;

    return shoppingAsync.when(
      data: (shopping) => cookingAsync.when(
        data: (cooking) => plansAsync.when(
          data: (plans) {
            final items = _calendarItems(
              t: t,
              shopping: shopping,
              cooking: cooking,
              plans: plans,
              activeSessions: cookingState.sessions,
            );
            final days = ActivityCalendarBuilder.monthDays(
              month: _visibleMonth,
              items: items,
            );
            final selectedItems =
                items
                    .where(
                      (item) =>
                          ActivityCalendarBuilder.dayKey(item.date) ==
                          _selectedDay,
                    )
                    .toList()
                  ..sort((a, b) => a.date.compareTo(b.date));
            final yearRange = _calendarYearRange(items);

            return ListView(
              primary: widget.primary,
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                _activityBottomPadding(context),
              ),
              children: [
                _CalendarMonthHeader(
                  month: _visibleMonth,
                  minYear: yearRange.$1,
                  maxYear: yearRange.$2,
                  onToday: () => setState(() {
                    final now = DateTime.now();
                    _visibleMonth = DateTime(now.year, now.month);
                    _selectedDay = ActivityCalendarBuilder.dayKey(now);
                  }),
                  onPrevious: () => setState(() {
                    _visibleMonth = DateTime(
                      _visibleMonth.year,
                      _visibleMonth.month - 1,
                    );
                    _selectedDay = DateTime(
                      _visibleMonth.year,
                      _visibleMonth.month,
                      1,
                    );
                  }),
                  onNext: () => setState(() {
                    _visibleMonth = DateTime(
                      _visibleMonth.year,
                      _visibleMonth.month + 1,
                    );
                    _selectedDay = DateTime(
                      _visibleMonth.year,
                      _visibleMonth.month,
                      1,
                    );
                  }),
                  onMonthChanged: (month) => setState(() {
                    _visibleMonth = DateTime(_visibleMonth.year, month);
                    _selectedDay = DateTime(_visibleMonth.year, month, 1);
                  }),
                  onYearChanged: (year) => setState(() {
                    _visibleMonth = DateTime(year, _visibleMonth.month);
                    _selectedDay = DateTime(year, _visibleMonth.month, 1);
                  }),
                ),
                const SizedBox(height: AppSpacing.xs),
                _CalendarGrid(
                  days: days,
                  selectedDay: _selectedDay,
                  onDaySelected: (day) => setState(() => _selectedDay = day),
                ),
                const SizedBox(height: AppSpacing.lg),
                _DayTimelineHeader(
                  day: _selectedDay,
                  itemCount: selectedItems.length,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (selectedItems.isEmpty)
                  _CalendarEmptyDay(t: t)
                else
                  ...selectedItems.map(
                    (item) => _CalendarEntryTile(item: item),
                  ),
                if (!activityUsesSplitWorkspaceForWidth(
                  MediaQuery.sizeOf(context).width,
                )) ...[
                  const SizedBox(height: AppSpacing.lg),
                  const _UnscheduledPlanShelf(
                    showHeader: true,
                    scrollable: false,
                  ),
                ],
              ],
            );
          },
          loading: () => const Center(child: AppleLoadingIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
        ),
        loading: () => const Center(child: AppleLoadingIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
      ),
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }

  List<ActivityCalendarItem> _calendarItems({
    required AppLocalizations t,
    required List<Map<String, dynamic>> shopping,
    required List<Map<String, dynamic>> cooking,
    required List<PlannedRecipe> plans,
    Map<String, RecipeCookingState> activeSessions = const {},
  }) {
    return [
      for (final entry in activeSessions.entries)
        ActivityCalendarItem(
          id: 'active_cooking:${entry.key}',
          type: ActivityCalendarItemType.cooking,
          date: entry.value.updatedAt,
          title: entry.value.recipe.title,
          subtitle:
              'Active Cooking • Step ${entry.value.currentStepIndex + 1}/${entry.value.recipe.steps.length}',
          route: RouteNames.cooking,
          extra: {
            'isActive': true,
            'recipe': entry.value.recipe,
            'currentStepIndex': entry.value.currentStepIndex,
            'totalSteps': entry.value.recipe.steps.length,
          },
        ),
      for (final plan in plans)
        if (plan.plannedFor != null)
          ActivityCalendarItem(
            id: 'plan:${plan.recipe.id}:${plan.plannedAt.toIso8601String()}',
            type: ActivityCalendarItemType.planned,
            date: plan.plannedFor!,
            title: plan.recipe.title,
            subtitle: t.planned,
            route: RouteNames.recipeDetailPath(plan.recipe.id),
          ),
      for (final item in shopping)
        if (_historyDate(item['completedAt']) != null)
          ActivityCalendarItem(
            id: 'shopping:${item['id'] ?? item['completedAt']}',
            type: ActivityCalendarItemType.shopping,
            date: _historyDate(item['completedAt'])!,
            title: t.shoppingHistory,
            subtitle: _shoppingItemSummary(item, t),
            amount: _shoppingHistoryTotal(item),
            currency: item['costCurrency']?.toString() ?? 'IDR',
            route: RouteNames.shopping,
            extra: {'historyType': 'shopping', 'item': item},
          ),
      for (final item in cooking)
        if (_historyDate(item['completedAt']) != null) ...[
          ActivityCalendarItem(
            id: 'cooking:${item['id'] ?? item['completedAt']}',
            type: ActivityCalendarItemType.cooking,
            date: _historyDate(item['completedAt'])!,
            title: item['recipeTitle']?.toString() ?? t.cookingHistory,
            subtitle: t.cookingHistory,
            amount: (item['costTotal'] as num?)?.toDouble() ?? 0,
            currency: item['costCurrency']?.toString() ?? 'IDR',
            route: item['recipeId'] == null
                ? null
                : RouteNames.recipeDetailPath(item['recipeId'].toString()),
            extra: {'historyType': 'cooking', 'item': item},
          ),
          if (((item['leftoverServings'] as num?)?.toDouble() ?? 0) > 0)
            ActivityCalendarItem(
              id: 'leftover:${item['id'] ?? item['completedAt']}',
              type: ActivityCalendarItemType.leftover,
              date: _historyDate(item['completedAt'])!,
              title: item['recipeTitle']?.toString() ?? t.recipe,
              subtitle: t.leftoversSaveTitle,
              route: RouteNames.pantry,
            ),
        ],
    ];
  }

  String _shoppingItemSummary(Map<String, dynamic> item, AppLocalizations t) {
    final items = item['items'];
    if (items is List && items.isNotEmpty) {
      final count = items.length;
      return count == 1 ? t.itemCountOne : t.itemCountOther(count);
    }
    return '';
  }

  (int, int) _calendarYearRange(List<ActivityCalendarItem> items) {
    final now = DateTime.now();
    var minYear = now.year - 3;
    var maxYear = now.year + 1;
    for (final item in items) {
      if (item.date.year < minYear) minYear = item.date.year;
      if (item.date.year > maxYear) maxYear = item.date.year;
    }
    return (minYear, maxYear);
  }
}

class _CalendarMonthHeader extends StatelessWidget {
  const _CalendarMonthHeader({
    required this.month,
    required this.minYear,
    required this.maxYear,
    required this.onPrevious,
    required this.onNext,
    required this.onMonthChanged,
    required this.onYearChanged,
    this.onToday,
  });

  final DateTime month;
  final int minYear;
  final int maxYear;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<int> onMonthChanged;
  final ValueChanged<int> onYearChanged;
  final VoidCallback? onToday;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final isCurrentMonth = month.year == now.year && month.month == now.month;

    final resolvedMinYear = minYear < month.year ? minYear : month.year;
    final resolvedMaxYear = maxYear > month.year ? maxYear : month.year;
    final t = AppLocalizations.of(context)!;

    return SleraCard.filled(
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
              _DropdownPill<int>(
                value: month.month,
                items: [
                  for (int m = 1; m <= 12; m++)
                    DropdownMenuItem(
                      value: m,
                      child: Text(
                        DateFormat.MMMM(
                          locale,
                        ).format(DateTime(month.year, m, 1)),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
                onChanged: onMonthChanged,
              ),
              const SizedBox(width: AppSpacing.xs),
              _DropdownPill<int>(
                value: month.year,
                items: [
                  for (int y = resolvedMinYear; y <= resolvedMaxYear; y++)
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
                onChanged: onYearChanged,
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isCurrentMonth && onToday != null) ...[
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: onToday,
                  child: Text(
                    t.todayAction,
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              SleraIconButton.ghost(
                onPressed: onPrevious,
                icon: CupertinoIcons.chevron_left,
                tooltip: t.prevMonthTooltip,
                size: SleraIconButtonSize.small,
              ),
              SleraIconButton.ghost(
                onPressed: onNext,
                icon: CupertinoIcons.chevron_right,
                tooltip: t.nextMonthTooltip,
                size: SleraIconButtonSize.small,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DropdownPill<T> extends StatelessWidget {
  const _DropdownPill({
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
          child: Icon(
            CupertinoIcons.chevron_down,
            size: 11,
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

class _DayTimelineHeader extends StatelessWidget {
  const _DayTimelineHeader({
    required this.day,
    required this.itemCount,
  });

  final DateTime day;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final formattedDay = DateFormat.EEEE(locale).format(day);
    final formattedDate = DateFormat.MMMd(locale).format(day);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$formattedDay, $formattedDate',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          if (itemCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: AppRadius.pillRadius,
              ),
              child: Text(
                '$itemCount',
                style: AppTypography.caption2.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CalendarEmptyDay extends StatelessWidget {
  const _CalendarEmptyDay({required this.t});

  final AppLocalizations t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SleraCard.filled(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      borderRadius: AppRadius.md,
      child: Row(
        children: [
          Icon(
            CupertinoIcons.calendar,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              t.noHistoryYet,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.days,
    required this.selectedDay,
    required this.onDaySelected,
  });

  final List<ActivityCalendarDay> days;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onDaySelected;

  @override
  Widget build(BuildContext context) {
    final firstWeekdayOffset = days.isEmpty ? 0 : days.first.day.weekday % 7;
    final cells = [for (var i = 0; i < firstWeekdayOffset; i++) null, ...days];
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);

    final weekDayLabels = List.generate(7, (index) {
      final date = DateTime(2026, 6, 7 + index);
      return DateFormat.E(locale).format(date);
    });

    return SleraCard.filled(
      padding: const EdgeInsets.all(AppSpacing.sm),
      borderRadius: AppRadius.md,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: weekDayLabels
                .map(
                  (label) => Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: AppSpacing.xs,
              crossAxisSpacing: AppSpacing.xs,
              childAspectRatio: 1.3,
            ),
            itemCount: cells.length,
            itemBuilder: (context, index) {
              final day = cells[index];
              if (day == null) return const SizedBox.shrink();
              return _CalendarDayCell(
                day: day,
                isSelected: day.day == selectedDay,
                onTap: () => onDaySelected(day.day),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.day,
    required this.isSelected,
    required this.onTap,
  });

  final ActivityCalendarDay day;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final isToday = day.day.year == now.year &&
        day.day.month == now.month &&
        day.day.day == now.day;
    final hasItems = day.totalCount > 0;

    final Border border;
    if (isSelected) {
      border = Border.all(color: theme.colorScheme.primary, width: 1.5);
    } else if (isToday) {
      border = Border.all(
        color: theme.colorScheme.primary.withValues(alpha: 0.8),
        width: 1.2,
      );
    } else {
      border = Border.all(
        color: theme.colorScheme.outlineVariant.withValues(alpha: 0.35),
        width: 0.8,
      );
    }

    final Color bgColor;
    if (isSelected) {
      bgColor = theme.colorScheme.primary;
    } else if (isToday) {
      bgColor = theme.colorScheme.primary.withValues(alpha: 0.08);
    } else {
      bgColor = AppColors.transparent;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: border,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.day.day}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: isSelected
                    ? theme.colorScheme.onPrimary
                    : (isToday
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface),
                fontWeight: isSelected || isToday || hasItems
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (day.plannedCount > 0)
                  _CalendarDot(
                    color: isSelected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.primary,
                  ),
                if (day.cookingCount > 0)
                  const _CalendarDot(color: AppColors.warning),
                if (day.shoppingCount > 0)
                  const _CalendarDot(color: AppColors.success),
                if (day.leftoverCount > 0)
                  _CalendarDot(color: theme.colorScheme.secondary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarDot extends StatelessWidget {
  const _CalendarDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 5,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _CalendarEntryTile extends StatelessWidget {
  const _CalendarEntryTile({required this.item});

  final ActivityCalendarItem item;

  @override
  Widget build(BuildContext context) {
    final historyType = item.extra['historyType']?.toString();
    final rawHistoryItem = item.extra['item'];
    if (rawHistoryItem is Map) {
      final historyItem = Map<String, dynamic>.from(rawHistoryItem);
      if (historyType == 'shopping') {
        return _ShoppingHistoryCard(item: historyItem);
      }
      if (historyType == 'cooking') {
        return _CookingHistoryCard(item: historyItem);
      }
    }

    final theme = Theme.of(context);
    final isActiveCooking = item.extra['isActive'] == true;
    final amount = item.amount > 0 && item.currency.isNotEmpty
        ? NumberFormat.currency(
            symbol: item.currency,
            decimalDigits: 0,
          ).format(item.amount)
        : '';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: SleraCard.elevated(
        padding: EdgeInsets.zero,
        borderRadius: AppRadius.card,
        child: ListTile(
            leading: Icon(
              isActiveCooking ? CupertinoIcons.flame_fill : _iconFor(item.type),
              color: isActiveCooking ? AppColors.error : _colorFor(item.type, theme),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isActiveCooking)
                  Container(
                    margin: const EdgeInsets.only(left: AppSpacing.xs),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                    child: Text(
                      'Cooking Now',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            subtitle: Text(
              isActiveCooking
                  ? item.subtitle
                  : [
                      DateFormat.Hm().format(item.date),
                      if (item.subtitle.isNotEmpty) item.subtitle,
                      if (amount.isNotEmpty) amount,
                    ].join(' · '),
            ),
            trailing: isActiveCooking
                ? FilledButton.tonal(
                    onPressed: () {
                      final recipe = item.extra['recipe'];
                      if (recipe is Recipe) {
                        context.push(RouteNames.cooking, extra: recipe);
                      } else if (item.route != null) {
                        context.push(item.route!, extra: item.extra);
                      }
                    },
                    child: const Text('Resume'),
                  )
                : (item.route == null
                    ? null
                    : const Icon(CupertinoIcons.chevron_right, size: 16)),
            onTap: item.route == null
                ? null
                : () {
                    final recipe = item.extra['recipe'];
                    if (item.route == RouteNames.cooking && recipe is Recipe) {
                      context.push(RouteNames.cooking, extra: recipe);
                    } else if (item.route!.startsWith('/kitchen')) {
                      context.go(item.route!, extra: item.extra);
                    } else {
                      context.push(item.route!, extra: item.extra);
                    }
                  },
        ),
      ),
    );
  }

  IconData _iconFor(ActivityCalendarItemType type) {
    return switch (type) {
      ActivityCalendarItemType.planned => CupertinoIcons.calendar,
      ActivityCalendarItemType.cooking => CupertinoIcons.flame,
      ActivityCalendarItemType.shopping => CupertinoIcons.cart,
      ActivityCalendarItemType.leftover => CupertinoIcons.archivebox,
    };
  }

  Color _colorFor(ActivityCalendarItemType type, ThemeData theme) {
    return switch (type) {
      ActivityCalendarItemType.planned => theme.colorScheme.primary,
      ActivityCalendarItemType.cooking => AppColors.warning,
      ActivityCalendarItemType.shopping => AppColors.success,
      ActivityCalendarItemType.leftover => theme.colorScheme.secondary,
    };
  }
}

class ActivityMonthlyStatsData {
  const ActivityMonthlyStatsData({
    required this.shoppingSpend,
    required this.cookingCost,
    required this.cookingCount,
    required this.averageCostPerServing,
    required this.missingPriceCount,
    required this.currency,
  });

  factory ActivityMonthlyStatsData.fromHistory({
    required DateTime month,
    required List<Map<String, dynamic>> shopping,
    required List<Map<String, dynamic>> cooking,
    required String fallbackCurrency,
  }) {
    final monthRange = ActivityMonthRange.forMonth(month);
    var shoppingSpend = 0.0;
    var cookingCost = 0.0;
    var cookingCount = 0;
    var servingTotal = 0.0;
    var missingPriceCount = 0;
    var currency = fallbackCurrency.isEmpty ? 'IDR' : fallbackCurrency;

    for (final item in shopping) {
      if (!monthRange.contains(_historyDate(item['completedAt']))) continue;
      final total = _shoppingHistoryTotal(item);
      if (total > 0) {
        shoppingSpend += total;
        currency = item['costCurrency']?.toString() ?? currency;
      }
    }

    for (final item in cooking) {
      if (!monthRange.contains(_historyDate(item['completedAt']))) continue;
      cookingCount++;
      final total = (item['costTotal'] as num?)?.toDouble() ?? 0.0;
      final servings = (item['costServings'] as num?)?.toDouble() ?? 0.0;
      if (total > 0) {
        cookingCost += total;
        currency = item['costCurrency']?.toString() ?? currency;
      }
      if (servings > 0 && total > 0) {
        servingTotal += servings;
      }
      missingPriceCount +=
          (item['costMissingPriceCount'] as num?)?.toInt() ?? 0;
    }

    return ActivityMonthlyStatsData(
      shoppingSpend: shoppingSpend,
      cookingCost: cookingCost,
      cookingCount: cookingCount,
      averageCostPerServing: servingTotal > 0 ? cookingCost / servingTotal : 0,
      missingPriceCount: missingPriceCount,
      currency: currency,
    );
  }

  final double shoppingSpend;
  final double cookingCost;
  final int cookingCount;
  final double averageCostPerServing;
  final int missingPriceCount;
  final String currency;
}

class ActivityMonthRange {
  const ActivityMonthRange({required this.start, required this.end});

  factory ActivityMonthRange.forMonth(DateTime month) {
    final start = DateTime(month.year, month.month);
    return ActivityMonthRange(
      start: start,
      end: DateTime(start.year, start.month + 1),
    );
  }

  final DateTime start;
  final DateTime end;

  bool contains(DateTime? value) {
    if (value == null) return false;
    final local = value.toLocal();
    return !local.isBefore(start) && local.isBefore(end);
  }
}

bool activityDateFallsInMonth(DateTime? value, DateTime month) {
  return ActivityMonthRange.forMonth(month).contains(value);
}

DateTime? _historyDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

double _activityBottomPadding(BuildContext context) {
  return 72 + MediaQuery.paddingOf(context).bottom;
}

double _shoppingHistoryTotal(Map<String, dynamic> item) {
  final snapshotTotal = (item['costTotal'] as num?)?.toDouble();
  if (snapshotTotal != null) return snapshotTotal;

  final items = item['items'];
  if (items is! List) return 0.0;
  var total = 0.0;
  for (final shopItem in items) {
    if (shopItem is Map) {
      total += (shopItem['price'] as num?)?.toDouble() ?? 0.0;
    }
  }
  return total;
}

class _ShoppingHistoryCard extends ConsumerWidget {
  const _ShoppingHistoryCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = (item['items'] as List?) ?? [];
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();
    final languageCode = Localizations.localeOf(context).languageCode;

    final snapshotTotal = (item['costTotal'] as num?)?.toDouble();
    var total = snapshotTotal ?? 0.0;
    var currency = item['costCurrency']?.toString() ?? 'IDR';
    if (snapshotTotal == null) {
      for (final shopItem in items) {
        if (shopItem is Map) {
          total += (shopItem['price'] as num?)?.toDouble() ?? 0.0;
          currency = shopItem['currency']?.toString() ?? currency;
        }
      }
    }

    final shopperName =
        item['shopperName']?.toString() ?? item['completedByName']?.toString();
    final dateStr = _formatDate(item['completedAt']);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: SleraCard.elevated(
        padding: EdgeInsets.zero,
        borderRadius: AppRadius.card,
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
            leading: const Icon(CupertinoIcons.cart),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(t.shoppingHistory),
                if (total > 0)
                  Text(
                    NumberFormat.currency(
                      symbol: currency,
                      decimalDigits: 0,
                    ).format(total),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
            subtitle: Text(
              shopperName != null && shopperName.isNotEmpty
                  ? '$dateStr • Shopper: $shopperName'
                  : dateStr,
            ),
            trailing: IconButton(
              icon: const Icon(CupertinoIcons.refresh_thick),
              onPressed: () => _redoList(context, ref, items),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: _HistoryDetailGroup(
                  child: Column(
                    children: [
                      for (final shopItem in items)
                        if (shopItem is Map)
                          _HistoryQuantityRow(
                            name: shopItem['name']?.toString() ?? '',
                            quantity: _formatStoredQuantity(
                              shopItem['quantity']?.toString() ?? '',
                              personalization,
                              languageCode,
                            ),
                            price: (shopItem['price'] as num?)?.toDouble(),
                            currency:
                                shopItem['currency']?.toString() ?? currency,
                          ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    );
  }

  Future<void> _redoList(
    BuildContext context,
    WidgetRef ref,
    List items,
  ) async {
    final controller = ref.read(shoppingListControllerProvider);
    final t = AppLocalizations.of(context)!;

    try {
      for (final item in items) {
        await controller.addItem(
          name: item['name'] ?? '',
          quantity: item['quantity'] ?? '',
        );
      }
      if (context.mounted) {
        SleraToast.success(
          context,
          t.shoppingRecipeIngredientsAdded(items.length),
          actionLabel: t.tapToView,
          openRoute: '${RouteNames.kitchen}?tab=shopping',
        );
      }
    } catch (_) {
      if (context.mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    }
  }

  String _formatDate(dynamic dt) {
    if (dt is Timestamp) {
      final d = dt.toDate();
      final h = d.hour.toString().padLeft(2, '0');
      final m = d.minute.toString().padLeft(2, '0');
      return '${d.day}/${d.month}/${d.year} - $h:$m';
    }
    return '';
  }
}

class _HistoryDetailGroup extends StatelessWidget {
  const _HistoryDetailGroup({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: child,
      ),
    );
  }
}

class _CookingHistoryCard extends ConsumerWidget {
  const _CookingHistoryCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final title = item['recipeTitle'] ?? t.recipe;
    final recipeId = item['recipeId'];
    final deductions = (item['pantryDeductions'] as List?) ?? [];
    final costTotal = (item['costTotal'] as num?)?.toDouble() ?? 0.0;
    final costCurrency = item['costCurrency']?.toString() ?? 'IDR';
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();
    final languageCode = Localizations.localeOf(context).languageCode;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: SleraCard.elevated(
        padding: EdgeInsets.zero,
        borderRadius: AppRadius.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: const Icon(CupertinoIcons.flame),
              title: Text('${t.cookingHistory}: $title'),
                subtitle: Text(
                  item['cookedByName'] != null &&
                          item['cookedByName'].toString().isNotEmpty
                      ? '${_formatDate(item['completedAt'])} • Chef: ${item['cookedByName']}'
                      : (item['completedByName'] != null &&
                              item['completedByName'].toString().isNotEmpty
                          ? '${_formatDate(item['completedAt'])} • Chef: ${item['completedByName']}'
                          : _formatDate(item['completedAt'])),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (costTotal > 0) ...[
                      Text(
                        _formatHistoryCost(costTotal, costCurrency),
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    const Icon(CupertinoIcons.chevron_right, size: 16),
                  ],
                ),
                onTap: () {
                  if (recipeId != null) {
                    context.push(RouteNames.recipeDetailPath(recipeId));
                  }
                },
              ),
            if (deductions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: _HistoryDetailGroup(
                  child: Column(
                    children: [
                      for (final deduction in deductions.take(4))
                        if (deduction is Map)
                          _HistoryQuantityRow(
                            name: deduction['displayName']?.toString() ?? '',
                            quantity: _formatHistoryAmount(
                              deduction['amount'],
                              deduction['unit']?.toString() ?? '',
                              personalization,
                              languageCode,
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            if (recipeId != null) _LatestNoteView(recipeId: recipeId),
          ],
        ),
      ),
    );
  }

  String _formatDate(dynamic dt) {
    if (dt is Timestamp) {
      final d = dt.toDate();
      final h = d.hour.toString().padLeft(2, '0');
      final m = d.minute.toString().padLeft(2, '0');
      return '${d.day}/${d.month}/${d.year} - $h:$m';
    }
    return '';
  }
}

String _formatHistoryCost(double total, String currency) {
  final resolvedCurrency = currency.trim().toUpperCase();
  final symbol = resolvedCurrency == 'IDR'
      ? 'Rp'
      : (resolvedCurrency == 'USD' ? '\$' : resolvedCurrency);
  return NumberFormat.currency(
    symbol: symbol == resolvedCurrency ? '$symbol ' : symbol,
    decimalDigits: total % 1 == 0 ? 0 : 2,
    locale: resolvedCurrency == 'IDR' ? 'id_ID' : 'en_US',
  ).format(total);
}

class _HistoryQuantityRow extends StatelessWidget {
  const _HistoryQuantityRow({
    required this.name,
    required this.quantity,
    this.price,
    this.currency,
  });

  final String name;
  final String quantity;
  final double? price;
  final String? currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (name.isEmpty && quantity.isEmpty && price == null) {
      return const SizedBox.shrink();
    }

    final formattedPrice = (price != null && price! > 0)
        ? _formatHistoryCost(price!, currency ?? 'IDR')
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ),
          if (quantity.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(
              quantity,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (formattedPrice != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(
              formattedPrice,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _formatStoredQuantity(
  String quantity,
  UserPersonalization personalization,
  String languageCode,
) {
  if (quantity.trim().isEmpty) return '';
  final formatted = CulinaryQuantityFormatter.displayStoredQuantity(
    quantity: quantity,
    isMetric: personalization.isMetric,
    region: personalization.region,
    languageCode: languageCode,
    style: personalization.quantityDisplayStyle,
  );
  return formatted.isEmpty ? quantity : formatted;
}

String _formatHistoryAmount(
  Object? amount,
  String unit,
  UserPersonalization personalization,
  String languageCode,
) {
  final value = amount is num
      ? amount.toDouble()
      : double.tryParse(amount?.toString() ?? '') ?? 0;
  final formatted = CulinaryQuantityFormatter.displayAmount(
    quantity: value,
    unit: unit,
    isMetric: personalization.isMetric,
    region: personalization.region,
    languageCode: languageCode,
    style: personalization.quantityDisplayStyle,
  );
  if (formatted.isNotEmpty) return formatted;
  return value > 0 ? '$value $unit'.trim() : '';
}

class _LatestNoteView extends ConsumerWidget {
  const _LatestNoteView({required this.recipeId});
  final String recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notes = ref.watch(latestRecipeNoteProvider(recipeId)).asData?.value;
    if (notes == null || notes.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl + 32,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              CupertinoIcons.pencil_outline,
              size: 12,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                notes,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UnscheduledPlanShelf extends ConsumerWidget {
  const _UnscheduledPlanShelf({
    this.showHeader = true,
    this.scrollable = false,
    this.primary,
  });

  final bool showHeader;
  final bool scrollable;
  final bool? primary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final plansAsync = ref.watch(cookingPlansProvider);

    return plansAsync.when(
      data: (plans) {
        final unscheduled = plans.where((p) => p.plannedFor == null).toList();

        if (unscheduled.isEmpty) {
          if (scrollable) {
            return Center(
              child: Text(
                t.noPlansYet,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        }

        Widget buildList() {
          return ListView.builder(
            shrinkWrap: !scrollable,
            physics: scrollable
                ? const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  )
                : const NeverScrollableScrollPhysics(),
            primary: primary,
            padding: EdgeInsets.symmetric(
              horizontal: scrollable ? AppSpacing.md : 0,
            ),
            itemCount: unscheduled.length,
            itemBuilder: (context, index) {
              final p = unscheduled[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: RecipeCard(
                  recipe: p.recipe,
                  onTap: () {
                    context.push(RouteNames.recipeDetailPath(p.recipe.id));
                  },
                  trailing: IconButton(
                    icon: const Icon(CupertinoIcons.ellipsis_vertical),
                    onPressed: () => _showActions(context, ref, p),
                  ),
                ),
              );
            },
          );
        }

        if (showHeader) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.sparkles,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      t.flexiblePlansCookAnytime,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (unscheduled.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: AppRadius.pillRadius,
                        ),
                        child: Text(
                          '${unscheduled.length}',
                          style: AppTypography.caption2.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (unscheduled.isEmpty)
                SleraCard.filled(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  borderRadius: AppRadius.md,
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.square_list,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          t.noFlexibleMealsQueued,
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else if (scrollable)
                Expanded(child: buildList())
              else
                buildList(),
            ],
          );
        }

        return buildList();
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }

  void _showActions(BuildContext context, WidgetRef ref, PlannedRecipe p) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);

    AppBottomSheet.show(
      context: context,
      title: p.recipe.title,
      useNavbarPadding: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
              child: Icon(
                CupertinoIcons.flame,
                color: theme.colorScheme.primary,
              ),
            ),
            title: Text(t.cookNow, style: AppTypography.labelMedium),
            onTap: () {
              Navigator.pop(context);
              context.push(RouteNames.cooking, extra: p.recipe);
            },
          ),
          ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.secondary.withValues(
                alpha: 0.1,
              ),
              child: Icon(
                CupertinoIcons.calendar,
                color: theme.colorScheme.secondary,
              ),
            ),
            title: Text(t.scheduleMeal, style: AppTypography.labelMedium),
            onTap: () async {
              Navigator.pop(context);
              final result = await MealPlanSchedulingSheet.show(
                context: context,
                recipeId: p.recipe.id,
                recipeTitle: p.recipe.title,
                defaultServings: p.recipe.servings,
                initialDate: p.plannedFor,
                initialMealType: p.type,
                initialServings: p.servings,
                initialLeftoversPlanned: p.leftoversPlanned,
                initialLeftoverServings: p.leftoverServings,
              );
              if (result != null) {
                social.togglePlan(
                  p.recipe.id,
                  false,
                  plannedFor: result.plannedFor,
                  type: result.type,
                  servings: result.servings,
                  leftoversPlanned: result.leftoversPlanned,
                  leftoverServings: result.leftoverServings,
                );
              }
            },
          ),
          ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
              child: Icon(
                CupertinoIcons.paperplane_fill,
                color: theme.colorScheme.primary,
              ),
            ),
            title: Text(t.sendToSleraChat, style: AppTypography.labelMedium),
            onTap: () {
              Navigator.pop(context);
              ShareToChatSheet.show(
                context,
                content: ShareableHistoryContent(
                  historyId: p.recipe.id,
                  type: 'cooking',
                  title: p.recipe.title,
                  subtitle: '${t.plannedForDate(p.plannedFor != null ? DateFormat.MMMd().format(p.plannedFor!) : t.todayAction)} (${p.servings} servings)',
                  items: p.recipe.ingredients.map((i) => i.name).toList(),
                ),
              );
            },
          ),
          ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.error.withValues(alpha: 0.1),
              child: Icon(CupertinoIcons.trash, color: theme.colorScheme.error),
            ),
            title: Text(
              t.remove,
              style: AppTypography.labelMedium.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            onTap: () {
              Navigator.pop(context);
              social.togglePlan(p.recipe.id, true);
            },
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

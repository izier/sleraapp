import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/culinary_quantity_formatter.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/ds/slera_ds.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';

import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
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
import '../../../chat/presentation/widgets/share_to_chat_sheet.dart';

final Map<String, DateFormat> _activityMonthFormatCache = {};
final Map<String, DateFormat> _activityWeekdayFormatCache = {};
final Map<String, DateFormat> _activityFullDayFormatCache = {};
final Map<String, DateFormat> _activityMonthDayFormatCache = {};
final Map<String, DateFormat> _activityHmFormatCache = {};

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
    final authState = ref.watch(authStateProvider);
    final user = authState.value;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = SleraBreakpoints.isDesktop(width);
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      width,
      compactPadding: AppSpacing.screenPadding,
    );
    if (user == null) {
      if (authState.isLoading) {
        return const Scaffold(body: AppleLoadingView());
      }
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            if (isDesktop)
              SleraSliverAppBar(
                title: t.activity,
                maxWidth: SleraBreakpoints.workspaceMaxWidth,
                sidePadding: sidePadding,
              )
            else
              SleraSliverAppBar(
                title: t.activity,
                sidePadding: sidePadding,
              ),
            SliverPadding(
              padding: EdgeInsets.only(
                bottom: isDesktop
                    ? AppSpacing.xxl
                    : FloatingNavBar.totalHeight(context),
              ),
              sliver: AppEmptyState.empty(
                useSliver: true,
                isFullPage: true,
                iconPair: AppIcons.activity,
                title: t.guestActivityTitle,
                message: t.guestActivityDescription,
                action: SleraButton.filled(
                  label: t.guestSignInAction,
                  onPressed: () => context.push(RouteNames.auth),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final useSplitWorkspace = activityUsesSplitWorkspaceForWidth(width);

    if (useSplitWorkspace) {
      final canPop = Navigator.of(context).canPop();
      return Scaffold(
        extendBodyBehindAppBar: true,
        appBar: SleraDesktopAppBar(
          automaticallyImplyLeading: canPop,
          title: t.activity,
          sidePadding: sidePadding,
          maxWidth: SleraBreakpoints.workspaceMaxWidth,
          actions: [
            SleraIconButton.tonal(
              appIcon: AppIcons.chartBar,
              tooltip: t.activityStatsTitle,
              onPressed: () => context.push(RouteNames.activityStats),
            ),
          ],
        ),
        body: Builder(
          builder: (bodyContext) => SafeArea(
            top: false,
            child: AdaptiveContentWidth(
              maxWidth: SleraBreakpoints.workspaceMaxWidth,
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                MediaQuery.paddingOf(bodyContext).top + AppSpacing.md,
                sidePadding,
                AppSpacing.md,
              ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final availableWidth = constraints.maxWidth;
                final shelfWidth = availableWidth >= 1024
                    ? 360.0
                    : math.min(360.0, availableWidth * 0.38);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _ActivityWorkspacePane(
                        title: t.activity,
                        iconPair: AppIcons.calendar,
                        child: const _ActivityCalendar(primary: false),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    SizedBox(
                      width: shelfWidth,
                      child: _ActivityWorkspacePane(
                        title: t.unscheduledShelf,
                        iconPair: AppIcons.squareList,
                        child: const _UnscheduledPlanShelf(
                          showHeader: false,
                          scrollable: true,
                          primary: false,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          ),
        ),
      );
    }

    return const Scaffold(
      body: _ActivityCalendar(primary: true, showLargeAppBar: true),
    );
  }
}

class _ActivityWorkspacePane extends StatelessWidget {
  const _ActivityWorkspacePane({
    required this.title,
    required this.iconPair,
    required this.child,
  });

  final String title;
  final AppIconPair iconPair;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return SleraCard.elevated(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 4,
            ),
            child: Row(
              children: [
                AppIcon(
                  iconPair,
                  selected: true,
                  size: AppIconSize.control,
                  color: ext.primaryText,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title3Emphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 0.5, color: ext.borderHairline),
          Expanded(child: ClipRect(child: child)),
        ],
      ),
    );
  }
}

class _ActivityCalendar extends ConsumerStatefulWidget {
  const _ActivityCalendar({
    this.primary,
    this.showLargeAppBar = false,
  });

  final bool? primary;
  final bool showLargeAppBar;

  @override
  ConsumerState<_ActivityCalendar> createState() => _ActivityCalendarState();
}

class _ActivityCalendarState extends ConsumerState<_ActivityCalendar> {
  late DateTime _visibleMonth;
  late DateTime _selectedDay;
  List<Map<String, dynamic>>? _lastShopping;
  List<Map<String, dynamic>>? _lastCooking;
  List<PlannedRecipe>? _lastPlans;
  _ActivityActiveSessionsSummary? _lastActiveSessions;
  Locale? _lastLocale;
  List<ActivityCalendarItem>? _cachedItems;
  DateTime? _lastDaysMonth;
  List<ActivityCalendarDay>? _cachedDays;
  (int, int)? _cachedYearRange;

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
    final activeSessionsSummary = ref.watch(
      cookingProvider.select(_ActivityActiveSessionsSummary.fromState),
    );
    final t = AppLocalizations.of(context)!;

    final width = MediaQuery.sizeOf(context).width;
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      width,
      compactPadding: AppSpacing.screenPadding,
    );

    final isInitialLoading =
        shoppingAsync.isLoading &&
        cookingAsync.isLoading &&
        plansAsync.isLoading &&
        !shoppingAsync.hasValue &&
        !cookingAsync.hasValue &&
        !plansAsync.hasValue;
    if (isInitialLoading) {
      if (!widget.showLargeAppBar) {
        return const Center(child: AppleLoadingIndicator());
      }
      return CustomScrollView(
        primary: widget.primary,
        slivers: [
          SleraSliverAppBar(
            title: t.activity,
            sidePadding: sidePadding,
            actions: [
              SleraIconButton.tonal(
                appIcon: AppIcons.chartBar,
                tooltip: t.activityStatsTitle,
                onPressed: () => context.push(RouteNames.activityStats),
              ),
            ],
          ),
          const AppleLoadingView(useSliver: true),
        ],
      );
    }

    final shopping = shoppingAsync.value ?? const <Map<String, dynamic>>[];
    final cooking = cookingAsync.value ?? const <Map<String, dynamic>>[];
    final plans = plansAsync.value ?? const <PlannedRecipe>[];
    final locale = Localizations.localeOf(context);

    final itemsDirty =
        _cachedItems == null ||
        !identical(_lastShopping, shopping) ||
        !identical(_lastCooking, cooking) ||
        !identical(_lastPlans, plans) ||
        _lastActiveSessions != activeSessionsSummary ||
        _lastLocale != locale;
    if (itemsDirty) {
      _lastShopping = shopping;
      _lastCooking = cooking;
      _lastPlans = plans;
      _lastActiveSessions = activeSessionsSummary;
      _lastLocale = locale;
      final rebuiltItems = _calendarItems(
        t: t,
        shopping: shopping,
        cooking: cooking,
        plans: plans,
        activeSessions: activeSessionsSummary.entries,
      );
      _cachedItems = rebuiltItems;
      _cachedYearRange = _calendarYearRange(rebuiltItems);
    }
    final items = _cachedItems!;

    final daysDirty =
        itemsDirty ||
        _cachedDays == null ||
        _lastDaysMonth?.year != _visibleMonth.year ||
        _lastDaysMonth?.month != _visibleMonth.month;
    if (daysDirty) {
      _lastDaysMonth = _visibleMonth;
      _cachedDays = ActivityCalendarBuilder.monthDays(
        month: _visibleMonth,
        items: items,
      );
    }
    final days = _cachedDays!;
    final selectedItems =
        (_selectedDay.year == _visibleMonth.year &&
                _selectedDay.month == _visibleMonth.month &&
                _selectedDay.day >= 1 &&
                _selectedDay.day <= days.length)
            ? days[_selectedDay.day - 1].items
            : (items
                  .where(
                    (item) =>
                        ActivityCalendarBuilder.dayKey(item.date) ==
                        _selectedDay,
                  )
                  .toList()
                ..sort((a, b) => a.date.compareTo(b.date)));
    final yearRange = _cachedYearRange!;
    final unscheduledPlans = widget.showLargeAppBar
        ? plans.where((p) => p.plannedFor == null).toList(growable: false)
        : const <PlannedRecipe>[];

    return CustomScrollView(
      primary: widget.primary,
      slivers: [
        if (widget.showLargeAppBar)
          SleraSliverAppBar(
            title: t.activity,
            sidePadding: sidePadding,
            actions: [
              SleraIconButton.tonal(
                appIcon: AppIcons.chartBar,
                tooltip: t.activityStatsTitle,
                onPressed: () => context.push(RouteNames.activityStats),
              ),
            ],
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: AdaptiveContentWidth(
              maxWidth: widget.showLargeAppBar ? 680 : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                ],
              ),
            ),
          ),
        ),
        if (selectedItems.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            sliver: SliverToBoxAdapter(
              child: AdaptiveContentWidth(
                maxWidth: widget.showLargeAppBar ? 680 : null,
                child: _CalendarEmptyDay(t: t),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            sliver: SliverList.builder(
              itemCount: selectedItems.length,
              itemBuilder: (_, index) => AdaptiveContentWidth(
                maxWidth: widget.showLargeAppBar ? 680 : null,
                child: RepaintBoundary(
                  child: _CalendarEntryTile(item: selectedItems[index]),
                ),
              ),
            ),
          ),
        if (unscheduledPlans.isNotEmpty) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            sliver: SliverToBoxAdapter(
              child: AdaptiveContentWidth(
                maxWidth: 680,
                child: _UnscheduledPlansHeader(count: unscheduledPlans.length),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            sliver: SliverList.builder(
              itemCount: unscheduledPlans.length,
              itemBuilder: (context, index) {
                final plan = unscheduledPlans[index];
                return AdaptiveContentWidth(
                  maxWidth: 680,
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: RepaintBoundary(
                    child: RecipeCard(
                      recipe: plan.recipe,
                      onTap: () {
                        context.push(
                          RouteNames.recipeDetailPath(plan.recipe.id),
                        );
                      },
                      trailing: SleraIconButton.ghost(
                        appIcon: AppIcons.more,
                        onPressed: () =>
                            _showUnscheduledPlanActions(context, ref, plan),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: SizedBox(
            height: widget.showLargeAppBar
                ? _activityBottomPadding(context)
                : AppSpacing.lg,
          ),
        ),
      ],
    );
  }

  List<ActivityCalendarItem> _calendarItems({
    required AppLocalizations t,
    required List<Map<String, dynamic>> shopping,
    required List<Map<String, dynamic>> cooking,
    required List<PlannedRecipe> plans,
    List<_ActivityActiveSessionItem> activeSessions = const [],
  }) {
    return [
      for (final entry in activeSessions)
        ActivityCalendarItem(
          id: 'active_cooking:${entry.recipeId}',
          type: ActivityCalendarItemType.cooking,
          date: entry.updatedAt,
          title: entry.recipe.title,
          subtitle:
              'Active Cooking • Step ${entry.currentStepIndex + 1}/${entry.totalSteps}',
          route: RouteNames.cooking,
          extra: {
            'isActive': true,
            'recipe': entry.recipe,
            'currentStepIndex': entry.currentStepIndex,
            'totalSteps': entry.totalSteps,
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

class _ActivityActiveSessionItem {
  const _ActivityActiveSessionItem({
    required this.recipeId,
    required this.recipe,
    required this.currentStepIndex,
    required this.totalSteps,
    required this.updatedAt,
  });

  final String recipeId;
  final Recipe recipe;
  final int currentStepIndex;
  final int totalSteps;
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is _ActivityActiveSessionItem &&
            other.recipeId == recipeId &&
            other.currentStepIndex == currentStepIndex &&
            other.totalSteps == totalSteps &&
            other.updatedAt == updatedAt &&
            other.recipe.title == recipe.title;
  }

  @override
  int get hashCode =>
      Object.hash(recipeId, currentStepIndex, totalSteps, updatedAt);
}

class _ActivityActiveSessionsSummary {
  const _ActivityActiveSessionsSummary(this.entries);

  factory _ActivityActiveSessionsSummary.fromState(CookingState state) {
    if (state.sessions.isEmpty) {
      return const _ActivityActiveSessionsSummary([]);
    }
    return _ActivityActiveSessionsSummary([
      for (final entry in state.sessions.entries)
        _ActivityActiveSessionItem(
          recipeId: entry.key,
          recipe: entry.value.recipe,
          currentStepIndex: entry.value.currentStepIndex,
          totalSteps: entry.value.recipe.steps.length,
          updatedAt: entry.value.updatedAt,
        ),
    ]);
  }

  final List<_ActivityActiveSessionItem> entries;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! _ActivityActiveSessionsSummary ||
        other.entries.length != entries.length) {
      return false;
    }
    for (var i = 0; i < entries.length; i++) {
      if (other.entries[i] != entries[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(entries);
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
    final ext = AppThemeExtension.of(context);
    final now = DateTime.now();
    final isCurrentMonth = month.year == now.year && month.month == now.month;

    final resolvedMinYear = minYear < month.year ? minYear : month.year;
    final resolvedMaxYear = maxYear > month.year ? maxYear : month.year;
    final t = AppLocalizations.of(context)!;

    final monthFormatter = _activityMonthFormatCache.putIfAbsent(
      locale,
      () => DateFormat.MMMM(locale),
    );
    final selectedMonthLabel = monthFormatter.format(
      DateTime(month.year, month.month, 1),
    );

    final isMini = SleraBreakpoints.of(context).isMini;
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
                    child: _DropdownPill<int>(
                      title: locale == 'id' ? 'Pilih Bulan' : 'Select Month',
                      value: month.month,
                      selectedLabel: selectedMonthLabel,
                      options: [
                        for (int m = 1; m <= 12; m++)
                          (
                            value: m,
                            label: monthFormatter.format(
                              DateTime(month.year, m, 1),
                            ),
                          ),
                      ],
                      onChanged: onMonthChanged,
                    ),
                  ),
                  SizedBox(width: isMini ? 2 : AppSpacing.xs),
                  _DropdownPill<int>(
                    title: locale == 'id' ? 'Pilih Tahun' : 'Select Year',
                    value: month.year,
                    selectedLabel: '${month.year}',
                    useTabularFigures: true,
                    options: [
                      for (int y = resolvedMinYear; y <= resolvedMaxYear; y++)
                        (value: y, label: '$y'),
                    ],
                    onChanged: onYearChanged,
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isCurrentMonth && onToday != null) ...[
                    Material(
                      color: AppColors.transparent,
                      borderRadius: AppRadius.smRadius,
                      child: InkWell(
                        onTap: onToday,
                        borderRadius: AppRadius.smRadius,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 36),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isMini ? AppSpacing.xs : AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            child: Center(
                              child: Text(
                                t.todayAction,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.subheadlineEmphasized
                                    .copyWith(color: ext.primaryText),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: isMini ? 2 : AppSpacing.xs),
                  ],
                  SleraIconButton.ghost(
                    onPressed: onPrevious,
                    appIcon: AppIcons.back,
                    tooltip: t.prevMonthTooltip,
                    size: SleraIconButtonSize.small,
                  ),
                  SizedBox(width: isMini ? 2 : AppSpacing.xs),
                  SleraIconButton.ghost(
                    onPressed: onNext,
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
  }
}

class _DropdownPill<T> extends StatelessWidget {
  const _DropdownPill({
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
      onTap: () => AppBottomSheet.showActionMenu(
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
      ),
      child: SizedBox(
        height: 36,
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

class _DayTimelineHeader extends StatelessWidget {
  const _DayTimelineHeader({required this.day, required this.itemCount});

  final DateTime day;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final formattedDay = _activityFullDayFormatCache
        .putIfAbsent(locale, () => DateFormat.EEEE(locale))
        .format(day);
    final formattedDate = _activityMonthDayFormatCache
        .putIfAbsent(locale, () => DateFormat.MMMd(locale))
        .format(day);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              '$formattedDay, $formattedDate',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.subheadlineEmphasized.copyWith(
                color: ext.textPrimary,
              ),
            ),
          ),
          if (itemCount > 0) ...[
            const SizedBox(width: AppSpacing.sm),
            SleraBadge(
              label: '$itemCount',
              tone: SleraBadgeTone.primary,
              compact: true,
            ),
          ],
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
    final ext = AppThemeExtension.of(context);
    return SleraCard.filled(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      borderRadius: AppRadius.md,
      child: Row(
        children: [
          AppIcon(
            AppIcons.calendar,
            size: AppIconSize.control,
            color: ext.textSecondary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              t.noHistoryYet,
              style: AppTypography.footnote.copyWith(color: ext.textSecondary),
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
    final ext = AppThemeExtension.of(context);
    final isMini = SleraBreakpoints.of(context).isMini;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cellAspectRatio = (isMini || textScale > 1.1) ? 0.78 : 1.0;

    final weekdayFormat = _activityWeekdayFormatCache.putIfAbsent(
      locale,
      () => DateFormat.E(locale),
    );
    final weekDayLabels = List.generate(7, (index) {
      final date = DateTime(2026, 6, 7 + index);
      return weekdayFormat.format(date);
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
                      style: AppTypography.caption2Emphasized.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
          Column(
            children: [
              for (var rowStart = 0; rowStart < cells.length; rowStart += 7) ...[
                if (rowStart > 0) const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    for (var col = 0; col < 7; col++) ...[
                      if (col > 0) const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: cellAspectRatio,
                          child: (rowStart + col < cells.length &&
                                  cells[rowStart + col] != null)
                              ? _CalendarDayCell(
                                  day: cells[rowStart + col]!,
                                  isSelected:
                                      cells[rowStart + col]!.day == selectedDay,
                                  onTap: () => onDaySelected(
                                    cells[rowStart + col]!.day,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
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
    final ext = AppThemeExtension.of(context);
    final now = DateTime.now();
    final isToday =
        day.day.year == now.year &&
        day.day.month == now.month &&
        day.day.day == now.day;
    final hasItems = day.totalCount > 0;

    final Border border;
    if (isSelected) {
      border = Border.all(color: AppColors.primary, width: 1.5);
    } else if (isToday) {
      border = Border.all(color: ext.primaryText, width: 1.2);
    } else {
      border = Border.all(color: ext.borderHairline, width: 0.75);
    }

    final Color bgColor;
    if (isSelected) {
      bgColor = AppColors.primary;
    } else if (isToday) {
      bgColor = ext.tonalBg;
    } else {
      bgColor = AppColors.transparent;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smRadius,
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: AppRadius.smRadius,
          border: border,
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${day.day.day}',
                  style: AppTypography.footnote.tabularFigures().copyWith(
                    color: isSelected
                        ? AppColors.textOnPrimary
                        : (isToday ? ext.primaryText : ext.textPrimary),
                    fontWeight: isSelected || isToday || hasItems
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                if (hasItems) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (day.plannedCount > 0)
                        _CalendarDot(
                          color: isSelected
                              ? AppColors.textOnPrimary
                              : ext.primaryText,
                        ),
                      if (day.cookingCount > 0)
                        _CalendarDot(
                          color: isSelected
                              ? AppColors.textOnPrimary.withValues(alpha: 0.85)
                              : ext.warningText,
                        ),
                      if (day.shoppingCount > 0)
                        _CalendarDot(
                          color: isSelected
                              ? AppColors.textOnPrimary.withValues(alpha: 0.72)
                              : ext.successText,
                        ),
                      if (day.leftoverCount > 0)
                        _CalendarDot(
                          color: isSelected
                              ? AppColors.textOnPrimary.withValues(alpha: 0.6)
                              : ext.aiText,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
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

    final ext = AppThemeExtension.of(context);
    final isActiveCooking = item.extra['isActive'] == true;
    final amount = item.amount > 0 && item.currency.isNotEmpty
        ? _formatHistoryCost(item.amount, item.currency)
        : '';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: SleraCard.elevated(
        padding: EdgeInsets.zero,
        borderRadius: AppRadius.card,
        child: ListTile(
          leading: AppIcon(
            isActiveCooking ? AppIcons.cook : _iconFor(item.type),
            selected: isActiveCooking,
            color: isActiveCooking ? ext.errorText : _colorFor(item.type, ext),
          ),
          title: Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.subheadlineEmphasized.copyWith(
              color: ext.textPrimary,
            ),
          ),
          subtitle: isActiveCooking
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      SleraBadge(
                        label: Localizations.localeOf(context).languageCode ==
                                'id'
                            ? 'Sedang Memasak'
                            : 'Cooking Now',
                        tone: SleraBadgeTone.error,
                        compact: true,
                      ),
                      if (item.subtitle.isNotEmpty)
                        Text(
                          item.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption1.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                    ],
                  ),
                )
              : Text(
                  [
                    _activityHmFormatCache
                        .putIfAbsent(
                          Intl.defaultLocale ?? '',
                          () => DateFormat.Hm(),
                        )
                        .format(item.date),
                    if (item.subtitle.isNotEmpty) item.subtitle,
                    if (amount.isNotEmpty) amount,
                  ].join(' · '),
                  style: AppTypography.caption1.tabularFigures().copyWith(
                    color: ext.textSecondary,
                  ),
                ),
          trailing: isActiveCooking
              ? SleraButton.tonal(
                  label: Localizations.localeOf(context).languageCode == 'id'
                      ? 'Lanjutkan'
                      : 'Resume',
                  size: SleraButtonSize.small,
                  onPressed: () {
                    final recipe = item.extra['recipe'];
                    if (recipe is Recipe) {
                      context.push(RouteNames.cooking, extra: recipe);
                    } else if (item.route != null) {
                      if (isShellBranchLocation(item.route!)) {
                        context.go(item.route!, extra: item.extra);
                      } else {
                        context.push(item.route!, extra: item.extra);
                      }
                    }
                  },
                )
              : (item.route == null
                    ? null
                    : AppIcon(
                        AppIcons.forward,
                        size: AppIconSize.inline,
                        color: ext.textTertiary,
                      )),
          onTap: item.route == null
              ? null
              : () {
                  final recipe = item.extra['recipe'];
                  if (item.route == RouteNames.cooking && recipe is Recipe) {
                    context.push(RouteNames.cooking, extra: recipe);
                  } else if (isShellBranchLocation(item.route!)) {
                    context.go(item.route!, extra: item.extra);
                  } else {
                    context.push(item.route!, extra: item.extra);
                  }
                },
        ),
      ),
    );
  }

  AppIconPair _iconFor(ActivityCalendarItemType type) {
    return switch (type) {
      ActivityCalendarItemType.planned => AppIcons.calendar,
      ActivityCalendarItemType.cooking => AppIcons.cook,
      ActivityCalendarItemType.shopping => AppIcons.shopping,
      ActivityCalendarItemType.leftover => AppIcons.pantry,
    };
  }

  Color _colorFor(ActivityCalendarItemType type, AppThemeExtension ext) {
    return switch (type) {
      ActivityCalendarItemType.planned => ext.primaryText,
      ActivityCalendarItemType.cooking => ext.warningText,
      ActivityCalendarItemType.shopping => ext.successText,
      ActivityCalendarItemType.leftover => ext.aiText,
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

DateTime? parseActivityHistoryDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

DateTime? _historyDate(Object? value) => parseActivityHistoryDate(value);

double _activityBottomPadding(BuildContext context) {
  return FloatingNavBar.totalHeight(context) + AppSpacing.md;
}

double activityShoppingHistoryTotal(Map<String, dynamic> item) {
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

double _shoppingHistoryTotal(Map<String, dynamic> item) =>
    activityShoppingHistoryTotal(item);

class _ShoppingHistoryCard extends ConsumerWidget {
  const _ShoppingHistoryCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = (item['items'] as List?) ?? [];
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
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
          leading: AppIcon(AppIcons.shopping, color: ext.successText),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  t.shoppingHistory,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.subheadlineEmphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
              ),
              if (total > 0) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  _formatHistoryCost(total, currency),
                  style: AppTypography.footnoteEmphasized
                      .tabularFigures()
                      .copyWith(color: ext.primaryText),
                ),
              ],
            ],
          ),
          subtitle: Text(
            shopperName != null && shopperName.isNotEmpty
                ? (Localizations.localeOf(context).languageCode == 'id'
                  ? '$dateStr • Pembeli: $shopperName'
                  : '$dateStr • Shopper: $shopperName')
                : dateStr,
            style: AppTypography.caption1.copyWith(color: ext.textSecondary),
          ),
          trailing: SleraIconButton.ghost(
            appIcon: AppIcons.refresh,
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
      await controller.addItems([
        for (final item in items)
          if (item is Map)
            (
              name: item['name']?.toString() ?? '',
              quantity: item['quantity']?.toString() ?? '',
              category: item['category']?.toString(),
              storageType: item['storageType']?.toString(),
              price: null,
              currency: null,
              ingredientId: item['ingredientId']?.toString(),
              needsMapping:
                  (item['ingredientId']?.toString().trim().isNotEmpty ?? false)
                  ? false
                  : null,
            ),
      ]);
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
    return SleraCard.filled(
      padding: const EdgeInsets.all(AppSpacing.sm),
      borderRadius: AppRadius.md,
      child: child,
    );
  }
}

class _CookingHistoryCard extends ConsumerWidget {
  const _CookingHistoryCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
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
              leading: AppIcon(AppIcons.cook, color: ext.warningText),
              title: Text(
                '${t.cookingHistory}: $title',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              subtitle: Text(
                item['cookedByName'] != null &&
                        item['cookedByName'].toString().isNotEmpty
                    ? '${_formatDate(item['completedAt'])} • Chef: ${item['cookedByName']}'
                    : (item['completedByName'] != null &&
                              item['completedByName'].toString().isNotEmpty
                          ? '${_formatDate(item['completedAt'])} • Chef: ${item['completedByName']}'
                          : _formatDate(item['completedAt'])),
                style: AppTypography.caption1.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (costTotal > 0) ...[
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 112),
                      child: Text(
                        _formatHistoryCost(costTotal, costCurrency),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.footnoteEmphasized
                            .tabularFigures()
                            .copyWith(color: ext.primaryText),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  AppIcon(
                    AppIcons.forward,
                    size: AppIconSize.inline,
                    color: ext.textTertiary,
                  ),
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

final Map<String, NumberFormat> _historyCostFormatCache = {};

String _formatHistoryCost(double total, String currency) {
  final resolvedCurrency = currency.trim().toUpperCase();
  final decimalDigits = total % 1 == 0 ? 0 : 2;
  final cacheKey = '$resolvedCurrency:$decimalDigits';
  final formatter = _historyCostFormatCache.putIfAbsent(cacheKey, () {
    final symbol = resolvedCurrency == 'IDR'
        ? 'Rp'
        : (resolvedCurrency == 'USD' ? '\$' : resolvedCurrency);
    return NumberFormat.currency(
      symbol: symbol == resolvedCurrency ? '$symbol ' : symbol,
      decimalDigits: decimalDigits,
      locale: resolvedCurrency == 'IDR' ? 'id_ID' : 'en_US',
    );
  });
  return formatter.format(total);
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
    final ext = AppThemeExtension.of(context);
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
              style: AppTypography.caption1.copyWith(color: ext.textPrimary),
            ),
          ),
          if (quantity.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              flex: 0,
              child: Text(
                quantity,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption1.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ),
          ],
          if (formattedPrice != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              flex: 0,
              child: Text(
                formattedPrice,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption1Emphasized
                    .tabularFigures()
                    .copyWith(color: ext.primaryText),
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
    final ext = AppThemeExtension.of(context);
    final notes = ref.watch(latestRecipeNoteProvider(recipeId)).asData?.value;
    if (notes == null || notes.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: SleraCard.outlined(
        padding: const EdgeInsets.all(AppSpacing.sm),
        borderRadius: AppRadius.md,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(
              AppIcons.edit,
              size: AppIconSize.inline,
              color: ext.primaryText,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                notes,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption1.copyWith(
                  fontStyle: FontStyle.italic,
                  color: ext.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UnscheduledPlansHeader extends StatelessWidget {
  const _UnscheduledPlansHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        children: [
          AppIcon(
            AppIcons.aiSparkles,
            size: AppIconSize.inline,
            color: ext.primaryText,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              t.flexiblePlansCookAnytime,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.headline.copyWith(color: ext.textPrimary),
            ),
          ),
          if (count > 0) ...[
            const SizedBox(width: AppSpacing.xs),
            SleraBadge(
              label: '$count',
              tone: SleraBadgeTone.primary,
              compact: true,
            ),
          ],
        ],
      ),
    );
  }
}

void _showUnscheduledPlanActions(
  BuildContext context,
  WidgetRef ref,
  PlannedRecipe p,
) {
  final t = AppLocalizations.of(context)!;
  final ext = AppThemeExtension.of(context);
  final social = ref.read(socialActionsProvider.notifier);

  AppBottomSheet.show(
    context: context,
    title: p.recipe.title,
    useNavbarPadding: true,
    child: Builder(
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: SleraGroupedSection(
          children: [
            SleraListTile(
              leadingIcon: AppIcons.cook,
              leadingTone: ext.primaryText,
              title: t.cookNow,
              showChevron: true,
              onTap: () {
                Navigator.of(sheetContext).pop();
                context.push(RouteNames.cooking, extra: p.recipe);
              },
            ),
            SleraListTile(
              leadingIcon: AppIcons.calendar,
              leadingTone: ext.infoText,
              title: t.scheduleMeal,
              showChevron: true,
              onTap: () async {
                Navigator.of(sheetContext).pop();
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
            SleraListTile(
              leadingIcon: AppIcons.send,
              title: t.sendToSleraChat,
              showChevron: true,
              onTap: () {
                Navigator.of(sheetContext).pop();
                final localeKey = Intl.defaultLocale ?? '';
                final formattedPlannedDate = p.plannedFor != null
                    ? _activityMonthDayFormatCache
                          .putIfAbsent(localeKey, () => DateFormat.MMMd())
                          .format(p.plannedFor!)
                    : t.todayAction;
                ShareToChatSheet.show(
                  context,
                  content: ShareableHistoryContent(
                    historyId: p.recipe.id,
                    type: 'cooking',
                    title: p.recipe.title,
                    subtitle:
                        '${t.plannedForDate(formattedPlannedDate)} (${p.servings} servings)',
                    items: p.recipe.ingredients.map((i) => i.name).toList(),
                  ),
                );
              },
            ),
            SleraListTile(
              leadingIcon: AppIcons.delete,
              title: t.remove,
              destructive: true,
              onTap: () {
                Navigator.of(sheetContext).pop();
                social.togglePlan(p.recipe.id, true);
              },
            ),
          ],
        ),
      ),
    ),
  );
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
    final ext = AppThemeExtension.of(context);
    final plansAsync = ref.watch(cookingPlansProvider);

    return plansAsync.when(
      data: (plans) {
        final unscheduled = plans.where((p) => p.plannedFor == null).toList();

        if (unscheduled.isEmpty) {
          if (scrollable) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                child: AppEmptyState.empty(
                  iconPair: AppIcons.calendar,
                  title: t.noPlansYet,
                  compact: true,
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
                  trailing: SleraIconButton.ghost(
                    appIcon: AppIcons.more,
                    onPressed: () =>
                        _showUnscheduledPlanActions(context, ref, p),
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
              _UnscheduledPlansHeader(count: unscheduled.length),
              const SizedBox(height: AppSpacing.sm),
              if (unscheduled.isEmpty)
                SleraCard.filled(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  borderRadius: AppRadius.md,
                  child: Row(
                    children: [
                      AppIcon(
                        AppIcons.squareList,
                        size: AppIconSize.control,
                        color: ext.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          t.noFlexibleMealsQueued,
                          style: AppTypography.caption1.copyWith(
                            color: ext.textSecondary,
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
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AppEmptyState.error(
            title: t.errorSomethingWentWrong,
            message: e.toString(),
          ),
        ),
      ),
    );
  }
}

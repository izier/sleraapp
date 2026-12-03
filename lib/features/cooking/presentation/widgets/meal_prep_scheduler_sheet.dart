import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../domain/entities/meal_prep_session.dart';
import '../../domain/services/meal_prep_order_synthesizer.dart';

class MealPrepSchedulerSheet extends ConsumerStatefulWidget {
  const MealPrepSchedulerSheet({
    super.key,
    required this.initialRecipes,
  });

  final List<Recipe> initialRecipes;

  static Future<void> show(
    BuildContext context, {
    required List<Recipe> initialRecipes,
  }) {
    final t = AppLocalizations.of(context);
    final title = t?.mealPrepBatchTitle ?? 'Meal Prep Batch & Order';
    return AppBottomSheet.show<void>(
      context: context,
      title: title,
      scrollable: false,
      child: MealPrepSchedulerSheet(initialRecipes: initialRecipes),
    );
  }

  @override
  ConsumerState<MealPrepSchedulerSheet> createState() =>
      _MealPrepSchedulerSheetState();
}

class _MealPrepSchedulerSheetState extends ConsumerState<MealPrepSchedulerSheet> {
  int _activeTabIndex = 0; // 0 = Timeline, 1 = Combined Grocery, 2 = Storage & Reheat
  late Map<String, int> _customTargetServings;
  late MealPrepSession _session;
  final Set<String> _completedTaskIds = {};
  bool _initializedLocale = false;

  @override
  void initState() {
    super.initState();
    _customTargetServings = {
      for (final r in widget.initialRecipes) r.id: (r.servings > 0 ? r.servings : 4),
    };
    _session = MealPrepOrderSynthesizer.synthesize(
      recipes: widget.initialRecipes,
      customTargetServings: _customTargetServings,
      isIndonesian: false,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedLocale) {
      _initializedLocale = true;
      _recomputeSession();
    }
  }

  void _recomputeSession() {
    final isIndonesian =
        Localizations.localeOf(context).languageCode.toLowerCase().startsWith('id');
    setState(() {
      _session = MealPrepOrderSynthesizer.synthesize(
        recipes: widget.initialRecipes,
        customTargetServings: _customTargetServings,
        isIndonesian: isIndonesian,
      );
    });
  }

  void _toggleTask(String taskId) {
    setState(() {
      if (_completedTaskIds.contains(taskId)) {
        _completedTaskIds.remove(taskId);
      } else {
        _completedTaskIds.add(taskId);
      }
    });
  }

  void _adjustPortion(String recipeId, int delta) {
    final current = _customTargetServings[recipeId] ?? 4;
    final next = (current + delta).clamp(1, 20);
    setState(() {
      _customTargetServings[recipeId] = next;
    });
    _recomputeSession();
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isIndonesian =
        Localizations.localeOf(context).languageCode.toLowerCase().startsWith('id');

    final t = AppLocalizations.of(context)!;
    final completedCount = _completedTaskIds.length;
    final totalTasks = _session.tasks.length;
    final progress = totalTasks > 0 ? completedCount / totalTasks : 0.0;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header summary bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      t.mealPrepBatchSummary(
                        _session.recipes.length,
                        _session.totalEstimatedMinutes,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    t.mealPrepCompletedTasks(completedCount, totalTasks),
                    style: AppTypography.caption1Emphasized
                        .tabularFigures()
                        .copyWith(color: ext.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs6),
              AppleLinearProgressIndicator(
                value: progress,
                height: 6,
                backgroundColor: ext.surfaceAltColor,
              ),
              const SizedBox(height: AppSpacing.sm),

              // Per-Recipe Portion Multipliers
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  itemCount: _session.recipes.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final batch = _session.recipes[index];
                    return SleraCard.outlined(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxs,
                      ),
                      borderRadius: AppRadius.md,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 140),
                            child: Text(
                              batch.recipe.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption1Emphasized.copyWith(
                                color: ext.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          SleraIconButton.ghost(
                            size: SleraIconButtonSize.small,
                            appIcon: AppIcons.removeCircle,
                            onPressed: () =>
                                _adjustPortion(batch.recipe.id, -1),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                            ),
                            child: Text(
                              '${batch.targetServings}p',
                              style: AppTypography.caption1Emphasized
                                  .tabularFigures()
                                  .copyWith(color: ext.primaryText),
                            ),
                          ),
                          SleraIconButton.ghost(
                            size: SleraIconButtonSize.small,
                            appIcon: AppIcons.addCircle,
                            onPressed: () => _adjustPortion(batch.recipe.id, 1),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              // Segmented tab control
              SleraTabBar<int>(
                selectedValue: _activeTabIndex,
                onChanged: (val) => setState(() => _activeTabIndex = val),
                items: [
                  SleraTabItem(value: 0, label: t.mealPrepTimeline),
                  SleraTabItem(value: 1, label: t.mealPrepCombinedGrocery),
                  SleraTabItem(value: 2, label: t.mealPrepStorageReheat),
                ],
              ),
            ],
          ),
          Divider(height: AppSpacing.md, thickness: 0.5, color: ext.dividerColor),

          // Tab Content
          Expanded(
            child: switch (_activeTabIndex) {
              0 => _buildTimelineTab(context, ext, isIndonesian),
              1 => _buildCombinedGroceryTab(context, ext, isIndonesian),
              _ => _buildStorageTab(context, ext, isIndonesian),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineTab(
    BuildContext context,
    AppThemeExtension ext,
    bool isIndonesian,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      itemCount: MealPrepPhaseType.values.length,
      itemBuilder: (context, phaseIndex) {
        final phase = MealPrepPhaseType.values[phaseIndex];
        final phaseTasks = _session.getTasksForPhase(phase);
        if (phaseTasks.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Phase Header
              Row(
                children: [
                  AppIcon(
                    switch (phase) {
                      MealPrepPhaseType.miseEnPlace => AppIcons.edit,
                      MealPrepPhaseType.marinateAndSeason => AppIcons.recipes,
                      MealPrepPhaseType.longCookKickoff => AppIcons.timer,
                      MealPrepPhaseType.activeCooking => AppIcons.cook,
                      MealPrepPhaseType.portionAndStore => AppIcons.pantry,
                    },
                    size: AppIconSize.control,
                    color: ext.primaryText,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      isIndonesian ? phase.labelId : phase.labelEn,
                      style: AppTypography.headline.copyWith(
                        color: ext.primaryText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),

              // Tasks in Phase
              ...phaseTasks.map((task) {
                final isDone = _completedTaskIds.contains(task.id);
                final taskBody = Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox.adaptive(
                      value: isDone,
                      onChanged: (_) => _toggleTask(task.id),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  task.title,
                                  style: AppTypography.subheadlineEmphasized
                                      .copyWith(
                                        decoration: isDone
                                            ? TextDecoration.lineThrough
                                            : null,
                                        color: isDone
                                            ? ext.textSecondary
                                            : ext.textPrimary,
                                      ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              SleraBadge(
                                label: '${task.estimatedMinutes} min',
                                tone: SleraBadgeTone.neutral,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            task.instruction,
                            style: AppTypography.footnote.copyWith(
                              color: isDone
                                  ? ext.textTertiary
                                  : ext.textSecondary,
                            ),
                          ),
                          if (task.chefTip != null) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: ext.warningBg,
                                borderRadius: AppRadius.smRadius,
                              ),
                              child: Row(
                                children: [
                                  AppIcon(
                                    AppIcons.aiSparkles,
                                    selected: true,
                                    size: AppIconSize.micro,
                                    color: ext.warningText,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Expanded(
                                    child: Text(
                                      task.chefTip!,
                                      style: AppTypography.caption2.copyWith(
                                        fontStyle: FontStyle.italic,
                                        color: ext.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: isDone
                      ? SleraCard.filled(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          borderRadius: AppRadius.md,
                          child: taskBody,
                        )
                      : SleraCard.outlined(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          borderRadius: AppRadius.md,
                          child: taskBody,
                        ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCombinedGroceryTab(
    BuildContext context,
    AppThemeExtension ext,
    bool isIndonesian,
  ) {
    // Collect all scaled ingredients
    final Map<String, ({String name, double totalQty, String unit, List<String> usedIn})> combined = {};

    for (final batch in _session.recipes) {
      for (final ing in batch.scaledIngredients) {
        final key = ing.name.toLowerCase().trim();
        final current = combined[key];
        if (current == null) {
          combined[key] = (
            name: ing.name,
            totalQty: ing.quantity,
            unit: ing.unit,
            usedIn: [batch.recipe.title],
          );
        } else {
          combined[key] = (
            name: current.name,
            totalQty: current.totalQty + ing.quantity,
            unit: current.unit.isNotEmpty ? current.unit : ing.unit,
            usedIn: {...current.usedIn, batch.recipe.title}.toList(),
          );
        }
      }
    }

    final items = combined.values.toList();

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      itemCount: items.length,
      separatorBuilder: (_, _) =>
          Divider(height: 0.5, thickness: 0.5, color: ext.dividerColor),
      itemBuilder: (context, index) {
        final item = items[index];
        final qtyString = item.totalQty == item.totalQty.toInt()
            ? '${item.totalQty.toInt()}'
            : item.totalQty.toStringAsFixed(1);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                    Text(
                      '${isIndonesian ? "Digunakan di: " : "Used in: "}${item.usedIn.join(', ')}',
                      style: AppTypography.caption1.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SleraBadge(
                label: '$qtyString ${item.unit}'.trim(),
                tone: SleraBadgeTone.primary,
                compact: true,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStorageTab(
    BuildContext context,
    AppThemeExtension ext,
    bool isIndonesian,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      itemCount: _session.storageGuidelines.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final guide = _session.storageGuidelines[index];

        return SleraCard.outlined(
          padding: const EdgeInsets.all(AppSpacing.md),
          borderRadius: AppRadius.md,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                guide.recipeTitle,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  SleraBadge(
                    icon: AppIcons.pantry,
                    label:
                        '${isIndonesian ? "Kulkas: " : "Fridge: "}${guide.fridgeShelfLifeDays} ${isIndonesian ? "hari" : "days"}',
                    tone: SleraBadgeTone.info,
                    compact: true,
                  ),
                  if (guide.freezerShelfLifeMonths > 0)
                    SleraBadge(
                      icon: AppIcons.chilledRest,
                      label:
                          '${isIndonesian ? "Freezer: " : "Freezer: "}${guide.freezerShelfLifeMonths} ${isIndonesian ? "bulan" : "mo"}',
                      tone: SleraBadgeTone.ai,
                      compact: true,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${isIndonesian ? "Cara Menghangatkan: " : "Reheat Tip: "}${guide.reheatInstructions}',
                style: AppTypography.footnote.copyWith(color: ext.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                '${isIndonesian ? "Tipe Wadah: " : "Container: "}${guide.containerTip}',
                style: AppTypography.caption1.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

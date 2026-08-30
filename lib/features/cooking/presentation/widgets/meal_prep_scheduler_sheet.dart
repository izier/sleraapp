import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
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
    return AppBottomSheet.show<void>(
      context: context,
      title: '🍱 Meal Prep Batch & Order',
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
    final theme = Theme.of(context);
    final isIndonesian =
        Localizations.localeOf(context).languageCode.toLowerCase().startsWith('id');

    final completedCount = _completedTaskIds.length;
    final totalTasks = _session.tasks.length;
    final progress = totalTasks > 0 ? completedCount / totalTasks : 0.0;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header summary bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_session.recipes.length} ${isIndonesian ? "Menu Siap Masak" : "Recipes Batching"} • ~${_session.totalEstimatedMinutes} min',
                      style: AppTypography.subheadlineEmphasized,
                    ),
                    Text(
                      '$completedCount / $totalTasks ${isIndonesian ? "selesai" : "done"}',
                      style: AppTypography.caption1.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Per-Recipe Portion Multipliers
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    itemCount: _session.recipes.length,
                    separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final batch = _session.recipes[index];
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: theme.colorScheme.outlineVariant),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              batch.recipe.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => _adjustPortion(batch.recipe.id, -1),
                              child: const Icon(CupertinoIcons.minus_circle, size: 18),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: Text(
                                '${batch.targetServings}p',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => _adjustPortion(batch.recipe.id, 1),
                              child: const Icon(CupertinoIcons.plus_circle, size: 18),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Segmented tab control
                CupertinoSlidingSegmentedControl<int>(
                  groupValue: _activeTabIndex,
                  children: {
                    0: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(isIndonesian ? 'Timeline Urutan' : 'Prep Timeline'),
                    ),
                    1: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(isIndonesian ? 'Bahan Gabungan' : 'Combined Grocery'),
                    ),
                    2: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(isIndonesian ? 'Panduan Simpan' : 'Storage & Reheat'),
                    ),
                  },
                  onValueChanged: (val) {
                    if (val != null) setState(() => _activeTabIndex = val);
                  },
                ),
              ],
            ),
          ),
          const Divider(height: AppSpacing.md),

          // Tab Content
          Expanded(
            child: switch (_activeTabIndex) {
              0 => _buildTimelineTab(context, theme, isIndonesian),
              1 => _buildCombinedGroceryTab(context, theme, isIndonesian),
              _ => _buildStorageTab(context, theme, isIndonesian),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineTab(BuildContext context, ThemeData theme, bool isIndonesian) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.xl),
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
                  Text(phase.emoji, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isIndonesian ? phase.labelId : phase.labelEn,
                      style: AppTypography.headline.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),

              // Tasks in Phase
              ...phaseTasks.map((task) {
                final isDone = _completedTaskIds.contains(task.id);

                return Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: isDone
                        ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3)
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: isDone
                          ? theme.colorScheme.outlineVariant.withValues(alpha: 0.5)
                          : theme.colorScheme.outlineVariant,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox.adaptive(
                        value: isDone,
                        activeColor: AppColors.primary,
                        onChanged: (_) => _toggleTask(task.id),
                      ),
                      const SizedBox(width: 4),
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
                                    style: AppTypography.subheadlineEmphasized.copyWith(
                                      decoration: isDone ? TextDecoration.lineThrough : null,
                                      color: isDone ? theme.colorScheme.onSurfaceVariant : null,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${task.estimatedMinutes} min',
                                    style: AppTypography.caption2.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              task.instruction,
                              style: AppTypography.footnote.copyWith(
                                color: isDone
                                    ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7)
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                            if (task.chefTip != null) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.star.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(AppRadius.sm),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(CupertinoIcons.lightbulb_fill, size: 12, color: AppColors.star),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        task.chefTip!,
                                        style: AppTypography.caption2.copyWith(
                                          fontStyle: FontStyle.italic,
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
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCombinedGroceryTab(BuildContext context, ThemeData theme, bool isIndonesian) {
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
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.xl),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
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
                    Text(item.name, style: AppTypography.subheadlineEmphasized),
                    Text(
                      '${isIndonesian ? "Digunakan di: " : "Used in: "}${item.usedIn.join(', ')}',
                      style: AppTypography.caption1.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  '$qtyString ${item.unit}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStorageTab(BuildContext context, ThemeData theme, bool isIndonesian) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.xl),
      itemCount: _session.storageGuidelines.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final guide = _session.storageGuidelines[index];

        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(guide.recipeTitle, style: AppTypography.subheadlineEmphasized),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  _StorageChip(
                    icon: CupertinoIcons.cube_box,
                    label: '${isIndonesian ? "Kulkas: " : "Fridge: "}${guide.fridgeShelfLifeDays} ${isIndonesian ? "hari" : "days"}',
                    color: AppColors.info,
                  ),
                  const SizedBox(width: 8),
                  if (guide.freezerShelfLifeMonths > 0)
                    _StorageChip(
                      icon: CupertinoIcons.snow,
                      label: '${isIndonesian ? "Freezer: " : "Freezer: "}${guide.freezerShelfLifeMonths} ${isIndonesian ? "bulan" : "mo"}',
                      color: AppColors.secondary,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${isIndonesian ? "Cara Menghangatkan: " : "Reheat Tip: "}${guide.reheatInstructions}',
                style: AppTypography.footnote,
              ),
              const SizedBox(height: 2),
              Text(
                '${isIndonesian ? "Tipe Wadah: " : "Container: "}${guide.containerTip}',
                style: AppTypography.caption1.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StorageChip extends StatelessWidget {
  const _StorageChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/kitchen_quantity_stepper.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/entities/ingredient.dart';

enum DepletionState {
  plenty,
  low,
  empty,
}

class DeductionReviewResult {
  const DeductionReviewResult({
    required this.adjustments,
    required this.depletionStates,
  });

  final Map<String, double> adjustments;
  final Map<String, DepletionState> depletionStates;

  Set<String> get depletedIngredientIds => depletionStates.entries
      .where((e) => e.value == DepletionState.empty)
      .map((e) => e.key)
      .toSet();

  Set<String> get lowStockIngredientIds => depletionStates.entries
      .where((e) => e.value == DepletionState.low)
      .map((e) => e.key)
      .toSet();

  Set<String> get plentyIngredientIds => depletionStates.entries
      .where((e) => e.value == DepletionState.plenty)
      .map((e) => e.key)
      .toSet();
}

class DeductionReviewSheet extends StatefulWidget {
  const DeductionReviewSheet({
    super.key,
    required this.recipe,
    required this.initialCheckedIds,
    required this.initialAdjustments,
  });

  final Recipe recipe;
  final Set<String> initialCheckedIds;
  final Map<String, double> initialAdjustments;

  static Future<DeductionReviewResult?> show(
    BuildContext context,
    Recipe recipe,
    Set<String> initialCheckedIds,
    Map<String, double> initialAdjustments,
  ) {
    return AppBottomSheet.show<DeductionReviewResult>(
      context: context,
      title: AppLocalizations.of(context)!.cookingDeductionTitle,
      useNavbarPadding: true,
      child: DeductionReviewSheet(
        recipe: recipe,
        initialCheckedIds: initialCheckedIds,
        initialAdjustments: initialAdjustments,
      ),
    );
  }

  @override
  State<DeductionReviewSheet> createState() => _DeductionReviewSheetState();
}

class _DeductionReviewSheetState extends State<DeductionReviewSheet> {
  late Map<String, double> _adjustments;
  late Set<String> _usedIds;
  late Map<String, DepletionState> _depletionStates;

  @override
  void initState() {
    super.initState();
    _usedIds = Set.from(widget.initialCheckedIds);
    _adjustments = {
      for (final ing in widget.recipe.ingredients)
        ing.id: widget.initialAdjustments[ing.id] ?? ing.quantity,
    };
    _depletionStates = {
      for (final ing in widget.recipe.ingredients)
        ing.id: DepletionState.plenty,
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(
              t.cookingDeductionMessage,
              style: AppTypography.subheadline.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              itemCount: widget.recipe.ingredients.length,
              itemBuilder: (context, index) {
                final ingredient = widget.recipe.ingredients[index];
                final isUsed = _usedIds.contains(ingredient.id);
                final amount = _adjustments[ingredient.id] ?? 0;

                return CheckboxListTile(
                  value: isUsed,
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _usedIds.add(ingredient.id);
                      } else {
                        _usedIds.remove(ingredient.id);
                      }
                    });
                  },
                  title: Text(ingredient.name, style: AppTypography.labelLarge),
                  subtitle: isUsed
                      ? Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '${t.cookingDeductionUsed}: ',
                                    style: AppTypography.caption1,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: _AmountAdjuster(
                                      value: amount,
                                      unit: ingredient.unit,
                                      onChanged: (val) {
                                        setState(() {
                                          _adjustments[ingredient.id] = val;
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              _DepletionStatusSelector(
                                selectedState:
                                    _depletionStates[ingredient.id] ??
                                    DepletionState.plenty,
                                onChanged: (state) {
                                  setState(() {
                                    _depletionStates[ingredient.id] = state;
                                  });
                                },
                              ),
                            ],
                          ),
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.huge,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(
                      context,
                      const DeductionReviewResult(
                        adjustments: {},
                        depletionStates: {},
                      ),
                    ),
                    child: Text(t.cookingDeductionSkip),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      final resultAdjustments = <String, double>{};
                      final resultDepletion = <String, DepletionState>{};
                      for (final id in _usedIds) {
                        resultAdjustments[id] = _adjustments[id] ?? 0;
                        resultDepletion[id] =
                            _depletionStates[id] ?? DepletionState.plenty;
                      }
                      Navigator.pop(
                        context,
                        DeductionReviewResult(
                          adjustments: resultAdjustments,
                          depletionStates: resultDepletion,
                        ),
                      );
                    },
                    child: Text(t.confirm),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountAdjuster extends StatelessWidget {
  const _AmountAdjuster({
    required this.value,
    required this.unit,
    required this.onChanged,
  });

  final double value;
  final String unit;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: IconButton(
            icon: const Icon(CupertinoIcons.minus_circle, size: 20),
            onPressed: value > 0
                ? () => onChanged(KitchenQuantityStepper.decrement(value, unit))
                : null,
            padding: EdgeInsets.zero,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs / 2,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.xs),
          ),
          child: Text(
            Ingredient.formatQuantity(value, unit),
            style: AppTypography.labelMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: IconButton(
            icon: const Icon(CupertinoIcons.plus_circle, size: 20),
            onPressed: () =>
                onChanged(KitchenQuantityStepper.increment(value, unit)),
            padding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}

class _DepletionStatusSelector extends StatelessWidget {
  const _DepletionStatusSelector({
    required this.selectedState,
    required this.onChanged,
  });

  final DepletionState selectedState;
  final ValueChanged<DepletionState> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final options = [
      (
        state: DepletionState.plenty,
        label: t.depletionStatusPlenty,
        color: AppColors.success,
        bgLight: AppColors.successSurface,
        bgDark: AppColors.successSurfaceDark,
      ),
      (
        state: DepletionState.low,
        label: t.depletionStatusLow,
        color: AppColors.warning,
        bgLight: AppColors.warningSurface,
        bgDark: AppColors.warningSurfaceDark,
      ),
      (
        state: DepletionState.empty,
        label: t.depletionStatusEmpty,
        color: AppColors.error,
        bgLight: AppColors.errorSurface,
        bgDark: AppColors.errorSurfaceDark,
      ),
    ];

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '${t.cookingDepletionStatus}:',
          style: AppTypography.caption2.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        for (final opt in options)
          _DepletionChip(
            label: opt.label,
            color: opt.color,
            isSelected: selectedState == opt.state,
            bgColor: isDark ? opt.bgDark : opt.bgLight,
            onTap: () => onChanged(opt.state),
          ),
      ],
    );
  }
}

class _DepletionChip extends StatelessWidget {
  const _DepletionChip({
    required this.label,
    required this.color,
    required this.isSelected,
    required this.bgColor,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool isSelected;
  final Color bgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs / 2,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? bgColor
              : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: isSelected
                ? color
                : theme.dividerColor.withValues(alpha: 0.3),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: isSelected
                    ? color
                    : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTypography.caption1.copyWith(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? color : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


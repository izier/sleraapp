import 'package:material_ui/material_ui.dart' hide Step;
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/kitchen_quantity_stepper.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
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
      scrollable: false,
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
    final ext = AppThemeExtension.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.cookingDeductionMessage,
          style: AppTypography.subheadline.copyWith(color: ext.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Text(
              '${_usedIds.length}/${widget.recipe.ingredients.length}',
              style: AppTypography.caption1Emphasized.copyWith(
                color: ext.textSecondary,
              ),
            ),
            const Spacer(),
            InkWell(
              borderRadius: AppRadius.pillRadius,
              onTap: () {
                setState(() {
                  if (_usedIds.length == widget.recipe.ingredients.length) {
                    _usedIds.clear();
                  } else {
                    _usedIds.addAll(
                      widget.recipe.ingredients.map((ing) => ing.id),
                    );
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  _usedIds.length == widget.recipe.ingredients.length
                      ? t.clearAll
                      : t.selectAction,
                  style: AppTypography.caption1Emphasized.copyWith(
                    color: ext.primaryText,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            physics: const BouncingScrollPhysics(),
            itemCount: widget.recipe.ingredients.length,
            separatorBuilder: (_, _) =>
                Divider(height: 0.5, thickness: 0.5, color: ext.dividerColor),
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
                title: Text(
                  ingredient.name,
                  style: AppTypography.labelLarge.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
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
                                  style: AppTypography.caption1.copyWith(
                                    color: ext.textSecondary,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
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
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: SleraButton.ghost(
                label: t.cookingDeductionSkip,
                width: double.infinity,
                onPressed: () => Navigator.pop(
                  context,
                  const DeductionReviewResult(
                    adjustments: {},
                    depletionStates: {},
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: SleraButton.filled(
                label: t.confirm,
                width: double.infinity,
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
              ),
            ),
          ],
        ),
      ],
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
    final ext = AppThemeExtension.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SleraIconButton.ghost(
          size: SleraIconButtonSize.small,
          appIcon: AppIcons.removeCircle,
          onPressed: value > 0
              ? () => onChanged(KitchenQuantityStepper.decrement(value, unit))
              : null,
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs,
          ),
          decoration: BoxDecoration(
            color: ext.surfaceAltColor,
            borderRadius: AppRadius.xsRadius,
          ),
          child: Text(
            Ingredient.formatQuantity(value, unit),
            style: AppTypography.labelMedium
                .tabularFigures()
                .copyWith(color: ext.textPrimary, fontWeight: FontWeight.w700),
          ),
        ),
        SleraIconButton.ghost(
          size: SleraIconButtonSize.small,
          appIcon: AppIcons.addCircle,
          onPressed: () =>
              onChanged(KitchenQuantityStepper.increment(value, unit)),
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
    final ext = AppThemeExtension.of(context);

    final options = [
      (
        state: DepletionState.plenty,
        label: t.depletionStatusPlenty,
        color: ext.successText,
        bgColor: ext.successBg,
      ),
      (
        state: DepletionState.low,
        label: t.depletionStatusLow,
        color: ext.warningText,
        bgColor: ext.warningBg,
      ),
      (
        state: DepletionState.empty,
        label: t.depletionStatusEmpty,
        color: ext.errorText,
        bgColor: ext.errorBg,
      ),
    ];

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '${t.cookingDepletionStatus}:',
          style: AppTypography.caption2.copyWith(color: ext.textSecondary),
        ),
        for (final opt in options)
          _DepletionChip(
            label: opt.label,
            color: opt.color,
            isSelected: selectedState == opt.state,
            bgColor: opt.bgColor,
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
    final ext = AppThemeExtension.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillRadius,
      child: AnimatedContainer(
        duration: AppAnimations.fast,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: isSelected ? bgColor : ext.surfaceAltColor,
          borderRadius: AppRadius.pillRadius,
          border: Border.all(
            color: isSelected ? color : ext.borderHairline,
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
                color: isSelected ? color : ext.textTertiary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: AppTypography.caption1.copyWith(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? color : ext.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


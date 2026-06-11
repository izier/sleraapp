import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/kitchen_quantity_stepper.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/entities/ingredient.dart';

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

  static Future<Map<String, double>?> show(
    BuildContext context,
    Recipe recipe,
    Set<String> initialCheckedIds,
    Map<String, double> initialAdjustments,
  ) {
    return AppBottomSheet.show<Map<String, double>>(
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

  @override
  void initState() {
    super.initState();
    _usedIds = Set.from(widget.initialCheckedIds);
    _adjustments = {
      for (final ing in widget.recipe.ingredients)
        ing.id: widget.initialAdjustments[ing.id] ?? ing.quantity,
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Container(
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
                      ? Row(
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
                    onPressed: () => Navigator.pop(context, <String, double>{}),
                    child: Text(t.cookingDeductionSkip),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      final result = <String, double>{};
                      for (final id in _usedIds) {
                        result[id] = _adjustments[id] ?? 0;
                      }
                      Navigator.pop(context, result);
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
        IconButton(
          icon: const Icon(CupertinoIcons.minus_circle, size: 20),
          onPressed: value > 0
              ? () => onChanged(KitchenQuantityStepper.decrement(value, unit))
              : null,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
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
        IconButton(
          icon: const Icon(CupertinoIcons.plus_circle, size: 20),
          onPressed: () => onChanged(
            KitchenQuantityStepper.increment(value, unit),
          ),
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }
}

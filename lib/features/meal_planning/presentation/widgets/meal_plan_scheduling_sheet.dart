import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';

class MealPlanScheduleResult {
  MealPlanScheduleResult({
    this.plannedFor,
    required this.type,
    required this.servings,
    required this.leftoversPlanned,
    required this.leftoverServings,
  });

  final DateTime? plannedFor;
  final String type;
  final int servings;
  final bool leftoversPlanned;
  final int leftoverServings;
}

class MealPlanSchedulingSheet extends StatefulWidget {
  const MealPlanSchedulingSheet({
    super.key,
    required this.recipeId,
    required this.recipeTitle,
    required this.defaultServings,
    this.initialDate,
    this.initialMealType,
    this.initialServings,
    this.initialLeftoversPlanned = false,
    this.initialLeftoverServings = 0,
  });

  final String recipeId;
  final String recipeTitle;
  final int defaultServings;
  final DateTime? initialDate;
  final String? initialMealType;
  final int? initialServings;
  final bool initialLeftoversPlanned;
  final int initialLeftoverServings;

  static Future<MealPlanScheduleResult?> show({
    required BuildContext context,
    required String recipeId,
    required String recipeTitle,
    required int defaultServings,
    DateTime? initialDate,
    String? initialMealType,
    int? initialServings,
    bool initialLeftoversPlanned = false,
    int initialLeftoverServings = 0,
  }) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show<MealPlanScheduleResult>(
      context: context,
      title: t.scheduleMeal,
      useNavbarPadding: true,
      child: MealPlanSchedulingSheet(
        recipeId: recipeId,
        recipeTitle: recipeTitle,
        defaultServings: defaultServings,
        initialDate: initialDate,
        initialMealType: initialMealType,
        initialServings: initialServings,
        initialLeftoversPlanned: initialLeftoversPlanned,
        initialLeftoverServings: initialLeftoverServings,
      ),
    );
  }

  @override
  State<MealPlanSchedulingSheet> createState() =>
      _MealPlanSchedulingSheetState();
}

class _MealPlanSchedulingSheetState extends State<MealPlanSchedulingSheet> {
  late bool _isSpecificDate;
  late DateTime _selectedDate;
  late String _mealType;
  late int _servings;
  late bool _leftoversPlanned;
  late int _leftoverServings;

  @override
  void initState() {
    super.initState();
    _isSpecificDate = true;
    _selectedDate = widget.initialDate ?? DateTime.now();
    _mealType = widget.initialMealType ?? 'dinner';
    _servings = widget.initialServings ?? widget.defaultServings;
    _leftoversPlanned = widget.initialLeftoversPlanned;
    _leftoverServings = widget.initialLeftoverServings;
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    final mealTypes = [
      {'value': 'breakfast', 'label': t.mealBreakfast},
      {'value': 'lunch', 'label': t.mealLunch},
      {'value': 'dinner', 'label': t.mealDinner},
      {'value': 'snack', 'label': t.mealSnacks},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Recipe title display
        Text(
          widget.recipeTitle,
          style: AppTypography.title3.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.sm),

        // Plan mode selector: Specific Date vs Flexible
        CupertinoSlidingSegmentedControl<bool>(
          groupValue: _isSpecificDate,
          children: {
            true: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
              child: Text(
                'Specific Date',
                style: AppTypography.footnote.copyWith(
                  fontWeight: _isSpecificDate ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
            false: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
              child: Text(
                'Flexible (Anytime)',
                style: AppTypography.footnote.copyWith(
                  fontWeight: !_isSpecificDate ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          },
          onValueChanged: (val) {
            if (val != null) setState(() => _isSpecificDate = val);
          },
        ),
        const SizedBox(height: AppSpacing.sm),

        if (_isSpecificDate) ...[
          // Date selection field
          InkWell(
            onTap: _selectDate,
            borderRadius: AppRadius.inputRadius,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.outlineVariant),
                borderRadius: AppRadius.inputRadius,
              ),
              child: Row(
                children: [
                  const Icon(CupertinoIcons.calendar, size: 20),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      DateFormat.yMMMMd(
                        Localizations.localeOf(context).toString(),
                      ).format(_selectedDate),
                      style: AppTypography.body,
                    ),
                  ),
                  Icon(
                    CupertinoIcons.chevron_right,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Meal type selector
          Text(t.mealTime, style: AppTypography.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: mealTypes.map((type) {
              final isSelected = _mealType == type['value'];
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                  child: ChoiceChip(
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        type['label']!,
                        style: AppTypography.footnote.copyWith(
                          color: isSelected
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.onSurface,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: theme.colorScheme.primary,
                    backgroundColor: appTheme.surfaceAltColor,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.chipRadius,
                    ),
                    showCheckmark: false,
                    onSelected: (val) {
                      if (val) {
                        setState(() {
                          _mealType = type['value']!;
                        });
                      }
                    },
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.sparkles,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Added to flexible cook-anytime queue. You can schedule a specific date whenever you are ready.',
                    style: AppTypography.footnote.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // Servings Adjuster
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(t.servings, style: AppTypography.labelMedium),
            Row(
              children: [
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: _servings > 1
                      ? () => setState(() => _servings--)
                      : null,
                  child: Icon(
                    CupertinoIcons.minus_circle,
                    size: 28,
                    color: _servings > 1
                        ? theme.colorScheme.primary
                        : theme.disabledColor,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Text(
                    _servings.toString(),
                    style: AppTypography.title3.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => setState(() => _servings++),
                  child: Icon(
                    CupertinoIcons.plus_circle,
                    size: 28,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        // Plan leftovers toggle
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.planLeftovers, style: AppTypography.labelMedium),
                  const SizedBox(height: 2),
                  Text(
                    t.leftoversSaveMessage,
                    style: AppTypography.caption1.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            CupertinoSwitch(
              value: _leftoversPlanned,
              activeTrackColor: theme.colorScheme.primary,
              onChanged: (val) {
                setState(() {
                  _leftoversPlanned = val;
                  if (val && _leftoverServings == 0) {
                    _leftoverServings = 1;
                  }
                });
              },
            ),
          ],
        ),

        // Leftover servings adjuster (only if leftovers toggle is on)
        if (_leftoversPlanned) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.sm),
                child: Text(
                  t.leftoverServingsLabel,
                  style: AppTypography.labelMedium.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Row(
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _leftoverServings > 0
                        ? () => setState(() => _leftoverServings--)
                        : null,
                    child: Icon(
                      CupertinoIcons.minus_circle,
                      size: 28,
                      color: _leftoverServings > 0
                          ? theme.colorScheme.primary
                          : theme.disabledColor,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Text(
                      _leftoverServings.toString(),
                      style: AppTypography.title3.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => setState(() => _leftoverServings++),
                    child: Icon(
                      CupertinoIcons.plus_circle,
                      size: 28,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],

        const SizedBox(height: AppSpacing.md),

        // Action buttons
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                  side: BorderSide(color: theme.colorScheme.outlineVariant),
                  foregroundColor: theme.colorScheme.onSurface,
                  textStyle: AppTypography.buttonMedium,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(t.cancel),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton(
                key: const Key('meal-plan-confirm'),
                style: FilledButton.styleFrom(
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  textStyle: AppTypography.buttonMedium,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
                ),
                onPressed: () {
                  Navigator.of(context).pop(
                    MealPlanScheduleResult(
                      plannedFor: _isSpecificDate ? _selectedDate : null,
                      type: _mealType,
                      servings: _servings,
                      leftoversPlanned: _leftoversPlanned,
                      leftoverServings: _leftoversPlanned
                          ? _leftoverServings
                          : 0,
                    ),
                  );
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(CupertinoIcons.checkmark_alt, size: 18),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(child: Text(t.savePlan)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

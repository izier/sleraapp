import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';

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
    _servings = (widget.initialServings ?? widget.defaultServings).clamp(1, 999);
    _leftoversPlanned = widget.initialLeftoversPlanned;
    _leftoverServings = _leftoversPlanned
        ? widget.initialLeftoverServings.clamp(1, _servings)
        : widget.initialLeftoverServings;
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
    final ext = AppThemeExtension.of(context);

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
          style: AppTypography.title3.copyWith(color: ext.primaryText),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.sm),

        // Plan mode selector: Specific Date vs Flexible
        SleraTabBar<bool>(
          selectedValue: _isSpecificDate,
          onChanged: (val) => setState(() => _isSpecificDate = val),
          items: [
            SleraTabItem(value: true, label: t.specificDate),
            SleraTabItem(value: false, label: t.flexibleAnytime),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        if (_isSpecificDate) ...[
          // Date selection field
          SleraCard.outlined(
            onTap: _selectDate,
            borderRadius: AppRadius.input,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                AppIcon(
                  AppIcons.calendar,
                  size: AppIconSize.control,
                  color: ext.primaryText,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    DateFormat.yMMMMd(
                      Localizations.localeOf(context).toString(),
                    ).format(_selectedDate),
                    style: AppTypography.body.copyWith(color: ext.textPrimary),
                  ),
                ),
                AppIcon(
                  AppIcons.forward,
                  size: AppIconSize.inline,
                  color: ext.textTertiary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Meal type selector
          Text(
            t.mealTime,
            style: AppTypography.labelMedium.copyWith(color: ext.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: mealTypes.map((type) {
              final isSelected = _mealType == type['value'];
              return SleraFilterChip(
                label: type['label']!,
                selected: isSelected,
                onSelected: () {
                  setState(() {
                    _mealType = type['value']!;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
        ] else ...[
          SleraCard.tonal(
            borderRadius: AppRadius.md,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                AppIcon(
                  AppIcons.aiSparkles,
                  color: ext.primaryText,
                  size: AppIconSize.control,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    t.addedToFlexibleQueue,
                    style: AppTypography.footnote.copyWith(
                      color: ext.textSecondary,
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
            Expanded(
              child: Text(
                t.servings,
                style: AppTypography.labelMedium.copyWith(
                  color: ext.textPrimary,
                ),
              ),
            ),
            _StepperControl(
              value: _servings,
              minValue: 1,
              decrementKey: const Key('servings-decrement'),
              incrementKey: const Key('servings-increment'),
              onDecrement: () => setState(() {
                _servings--;
                if (_leftoversPlanned && _leftoverServings > _servings) {
                  _leftoverServings = _servings;
                }
              }),
              onIncrement: () => setState(() => _servings++),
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
                  Text(
                    t.planLeftovers,
                    style: AppTypography.labelMedium.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    t.leftoversSaveMessage,
                    style: AppTypography.caption1.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: _leftoversPlanned,
              onChanged: (val) {
                setState(() {
                  _leftoversPlanned = val;
                  if (val) {
                    if (_leftoverServings <= 0) {
                      _leftoverServings = 1;
                    } else if (_leftoverServings > _servings) {
                      _leftoverServings = _servings;
                    }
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
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sm),
                  child: Text(
                    t.leftoverServingsLabel,
                    style: AppTypography.labelMedium.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                ),
              ),
              _StepperControl(
                value: _leftoverServings.clamp(1, _servings),
                minValue: 1,
                maxValue: _servings,
                decrementKey: const Key('leftover-decrement'),
                incrementKey: const Key('leftover-increment'),
                onDecrement: () => setState(() => _leftoverServings--),
                onIncrement: () => setState(() => _leftoverServings++),
              ),
            ],
          ),
        ],

        const SizedBox(height: AppSpacing.md),

        // Action buttons
        Row(
          children: [
            Expanded(
              child: SleraButton.outlined(
                onPressed: () => Navigator.of(context).pop(),
                label: t.cancel,
                width: double.infinity,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: SleraButton.filled(
                key: const Key('meal-plan-confirm'),
                onPressed: () {
                  Navigator.of(context).pop(
                    MealPlanScheduleResult(
                      plannedFor: _isSpecificDate ? _selectedDate : null,
                      type: _mealType,
                      servings: _servings,
                      leftoversPlanned: _leftoversPlanned,
                      leftoverServings: _leftoversPlanned
                          ? _leftoverServings.clamp(1, _servings)
                          : 0,
                    ),
                  );
                },
                icon: const AppIcon(AppIcons.check, size: AppIconSize.inline),
                label: t.savePlan,
                width: double.infinity,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StepperControl extends StatelessWidget {
  const _StepperControl({
    required this.value,
    required this.minValue,
    this.maxValue,
    this.decrementKey,
    this.incrementKey,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int value;
  final int minValue;
  final int? maxValue;
  final Key? decrementKey;
  final Key? incrementKey;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final canDecrement = value > minValue;
    final canIncrement = maxValue == null || value < maxValue!;

    return Row(
      children: [
        SleraIconButton.ghost(
          key: decrementKey,
          appIcon: AppIcons.removeCircle,
          size: SleraIconButtonSize.medium,
          iconColor: canDecrement ? ext.primaryText : ext.textTertiary,
          onPressed: canDecrement ? onDecrement : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Text(
            value.toString(),
            style: AppTypography.title3
                .tabularFigures()
                .copyWith(color: ext.textPrimary),
          ),
        ),
        SleraIconButton.ghost(
          key: incrementKey,
          appIcon: AppIcons.addCircle,
          size: SleraIconButtonSize.medium,
          iconColor: canIncrement ? ext.primaryText : ext.textTertiary,
          onPressed: canIncrement ? onIncrement : null,
        ),
      ],
    );
  }
}

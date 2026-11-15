import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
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
                  const AppIcon(AppIcons.calendar, size: AppIconSize.control),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      DateFormat.yMMMMd(
                        Localizations.localeOf(context).toString(),
                      ).format(_selectedDate),
                      style: AppTypography.body,
                    ),
                  ),
                  AppIcon(
                    AppIcons.forward,
                    size: AppIconSize.inline,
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
          SleraCard.tonal(
            borderRadius: AppRadius.md,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                AppIcon(
                  AppIcons.aiSparkles,
                  color: theme.colorScheme.primary,
                  size: AppIconSize.control,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    t.addedToFlexibleQueue,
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
            _StepperControl(
              value: _servings,
              minValue: 1,
              onDecrement: () => setState(() => _servings--),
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
            Switch.adaptive(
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
              _StepperControl(
                value: _leftoverServings,
                minValue: 0,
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
                          ? _leftoverServings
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
    required this.onDecrement,
    required this.onIncrement,
  });

  final int value;
  final int minValue;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canDecrement = value > minValue;

    return Row(
      children: [
        SleraIconButton.ghost(
          appIcon: AppIcons.removeCircle,
          size: SleraIconButtonSize.medium,
          iconColor: canDecrement
              ? theme.colorScheme.primary
              : theme.disabledColor,
          onPressed: canDecrement ? onDecrement : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Text(
            value.toString(),
            style: AppTypography.title3.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        SleraIconButton.ghost(
          appIcon: AppIcons.addCircle,
          size: SleraIconButtonSize.medium,
          iconColor: theme.colorScheme.primary,
          onPressed: onIncrement,
        ),
      ],
    );
  }
}

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/nutrition_info.dart';
import 'nutriscore_badge.dart';

/// Interactive Nutrition Facts Card displaying macro distribution, calories, Nutri-Score, and micros.
class NutritionFactsCard extends StatefulWidget {
  const NutritionFactsCard({
    super.key,
    required this.nutrition,
    this.servings = 1,
    this.showServingToggle = true,
  });

  final NutritionInfo nutrition;
  final int servings;
  final bool showServingToggle;

  @override
  State<NutritionFactsCard> createState() => _NutritionFactsCardState();
}

class _NutritionFactsCardState extends State<NutritionFactsCard> {
  bool _showPerServing = true;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final displayMultiplier = _showPerServing ? 1.0 : widget.servings.toDouble();
    final data = widget.nutrition.scaled(displayMultiplier);
    final macroRatios = data.macroPercentages;
    final healthTags = data.healthTags;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Title + NutriScore + Optional Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    CupertinoIcons.flame_fill,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    t.nutritionFacts,
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              if (data.nutriScore != null)
                NutriScoreBadge(grade: data.nutriScore!, size: NutriScoreSize.small),
            ],
          ),

          if (widget.showServingToggle && widget.servings > 1) ...[
            const SizedBox(height: AppSpacing.sm),
            CupertinoSlidingSegmentedControl<bool>(
              groupValue: _showPerServing,
              children: {
                true: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Text(
                    t.perServing,
                    style: AppTypography.caption1Emphasized,
                  ),
                ),
                false: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Text(
                    '${t.totalRecipe} (${widget.servings}x)',
                    style: AppTypography.caption1Emphasized,
                  ),
                ),
              },
              onValueChanged: (val) {
                if (val != null) setState(() => _showPerServing = val);
              },
            ),
          ],

          const SizedBox(height: AppSpacing.md),

          // Calorie Banner + Main Macro Numbers
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${data.calories.round()}',
                style: AppTypography.largeTitleEmphasized.copyWith(
                  fontWeight: FontWeight.w900,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'kcal',
                style: AppTypography.subheadline.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (data.servingSize != null)
                Text(
                  data.servingSize!,
                  style: AppTypography.caption1.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // Macro Distribution Horizontal Stacked Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  Expanded(
                    flex: (macroRatios['protein']! * 100).round().clamp(1, 100),
                    child: Container(color: AppColors.primary),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: (macroRatios['carbs']! * 100).round().clamp(1, 100),
                    child: Container(color: AppColors.secondary),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: (macroRatios['fat']! * 100).round().clamp(1, 100),
                    child: Container(color: AppColors.secondaryDark),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // 3-Column Macro Grid
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _MacroMetricTile(
                label: t.protein,
                amount: '${data.protein.toStringAsFixed(1)}g',
                color: AppColors.primary,
                percentage: '${(macroRatios['protein']! * 100).round()}%',
              ),
              _MacroMetricTile(
                label: t.carbs,
                amount: '${data.carbohydrates.toStringAsFixed(1)}g',
                color: AppColors.secondary,
                percentage: '${(macroRatios['carbs']! * 100).round()}%',
              ),
              _MacroMetricTile(
                label: t.fat,
                amount: '${data.fat.toStringAsFixed(1)}g',
                color: AppColors.secondaryDark,
                percentage: '${(macroRatios['fat']! * 100).round()}%',
              ),
            ],
          ),

          // Micro-nutrients Grid (Fiber, Sugar, Saturated Fat, Sodium)
          if (data.fiber != null || data.sugar != null || data.saturatedFat != null || data.sodium != null) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              children: [
                if (data.fiber != null)
                  _MicroNutrientPill(
                    label: t.fiber,
                    value: '${data.fiber!.toStringAsFixed(1)}g',
                  ),
                if (data.sugar != null)
                  _MicroNutrientPill(
                    label: t.sugar,
                    value: '${data.sugar!.toStringAsFixed(1)}g',
                  ),
                if (data.saturatedFat != null)
                  _MicroNutrientPill(
                    label: t.saturatedFat,
                    value: '${data.saturatedFat!.toStringAsFixed(1)}g',
                  ),
                if (data.sodium != null)
                  _MicroNutrientPill(
                    label: t.sodium,
                    value: '${data.sodium!.round()}mg',
                  ),
              ],
            ),
          ],

          // Health / Dietary Badges
          if (healthTags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: healthTags.map((tag) {
                final label = _getHealthTagLabel(tag, t);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: AppRadius.pillRadius,
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    label,
                    style: AppTypography.caption2Emphasized.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  String _getHealthTagLabel(String tag, AppLocalizations t) {
    switch (tag) {
      case 'highProtein':
        return '⚡ ${t.highProtein}';
      case 'lowCarb':
        return '🥗 ${t.lowCarb}';
      case 'lowCalorie':
        return '🌱 ${t.lowCalorie}';
      case 'highFiber':
        return '🌾 ${t.highFiber}';
      case 'lowSodium':
        return '🧂 ${t.lowSodium}';
      case 'ketoFriendly':
        return '🥑 ${t.ketoFriendly}';
      default:
        return tag;
    }
  }
}

class _MacroMetricTile extends StatelessWidget {
  const _MacroMetricTile({
    required this.label,
    required this.amount,
    required this.color,
    required this.percentage,
  });

  final String label;
  final String amount;
  final Color color;
  final String percentage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTypography.caption1.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          amount,
          style: AppTypography.subheadlineEmphasized.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          percentage,
          style: AppTypography.caption2.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _MicroNutrientPill extends StatelessWidget {
  const _MicroNutrientPill({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: AppTypography.caption1.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: AppTypography.caption1Emphasized.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

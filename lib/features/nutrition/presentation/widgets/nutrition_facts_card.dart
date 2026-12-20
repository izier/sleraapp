import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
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
    final ext = AppThemeExtension.of(context);

    final servings = widget.servings > 0 ? widget.servings.toDouble() : 1.0;
    final isPerRecipe = widget.nutrition.basis == 'per_recipe' && servings > 1;
    final perServingData = isPerRecipe
        ? widget.nutrition.scaled(1.0 / servings)
        : widget.nutrition;
    final data = _showPerServing
        ? perServingData
        : (isPerRecipe
              ? widget.nutrition
              : widget.nutrition.scaled(servings));
    final macroRatios = data.macroPercentages;
    final healthTags = perServingData.healthTags;

    return SleraCard.elevated(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Title + NutriScore + Optional Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  AppIcon(
                    AppIcons.cook,
                    selected: true,
                    color: ext.primaryText,
                    size: AppIconSize.control,
                  ),
                  const SizedBox(width: AppSpacing.xs6),
                  Text(
                    t.nutritionFacts,
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ],
              ),
              if (data.nutriScore != null)
                NutriScoreBadge(
                  grade: data.nutriScore!,
                  size: NutriScoreSize.small,
                ),
            ],
          ),

          if (widget.showServingToggle && widget.servings > 1) ...[
            const SizedBox(height: AppSpacing.sm),
            SleraTabBar<bool>(
              selectedValue: _showPerServing,
              onChanged: (val) => setState(() => _showPerServing = val),
              items: [
                SleraTabItem(value: true, label: t.perServing),
                SleraTabItem(
                  value: false,
                  label: '${t.totalRecipe} (${widget.servings}x)',
                ),
              ],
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
                  color: ext.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'kcal',
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              const Spacer(),
              if (data.servingSize != null)
                Text(
                  _showPerServing
                      ? data.servingSize!
                      : '${widget.servings} × ${data.servingSize!}',
                  style: AppTypography.caption1.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // Macro Distribution Horizontal Stacked Bar
          ClipRRect(
            borderRadius: AppRadius.xsRadius,
            child: SizedBox(
              height: AppSpacing.sm,
              child: Row(
                children: [
                  Expanded(
                    flex: (macroRatios['protein']! * 100).round().clamp(1, 100),
                    child: Container(color: AppColors.primary),
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Expanded(
                    flex: (macroRatios['carbs']! * 100).round().clamp(1, 100),
                    child: Container(color: AppColors.secondary),
                  ),
                  const SizedBox(width: AppSpacing.xxs),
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
          if (data.fiber != null ||
              data.sugar != null ||
              data.saturatedFat != null ||
              data.sodium != null) ...[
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
              spacing: AppSpacing.xs6,
              runSpacing: AppSpacing.xs6,
              children: healthTags.map((tag) {
                final label = _getHealthTagLabel(tag, t);
                return SleraBadge(
                  label: label,
                  tone: SleraBadgeTone.primary,
                  compact: true,
                  showBorder: true,
                );
              }).toList(),
            ),
          ],

          // Optional Provenance / Basis Metadata
          if (_hasMetadata(data)) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs6,
              runSpacing: AppSpacing.xs,
              children: _buildMetadataBadges(data, t, ext),
            ),
          ],
        ],
      ),
    );
  }

  bool _hasMetadata(NutritionInfo data) {
    return (data.basis?.trim().isNotEmpty ?? false) ||
        (data.source?.trim().isNotEmpty ?? false) ||
        (data.confidence?.trim().isNotEmpty ?? false);
  }

  List<Widget> _buildMetadataBadges(
    NutritionInfo data,
    AppLocalizations t,
    AppThemeExtension ext,
  ) {
    final labels = <String>[];
    final basisLabel = _formatBasisLabel(data.basis, t);
    if (basisLabel != null) labels.add(basisLabel);
    final sourceLabel = _formatSourceLabel(data.source);
    if (sourceLabel != null) labels.add(sourceLabel);
    final confidenceLabel = _formatConfidenceLabel(data.confidence);
    if (confidenceLabel != null) labels.add(confidenceLabel);

    return labels
        .map(
          (label) => SleraBadge(
            label: label,
            tone: SleraBadgeTone.neutral,
            compact: true,
            showBorder: true,
          ),
        )
        .toList(growable: false);
  }

  String? _formatBasisLabel(String? basis, AppLocalizations t) {
    if (!_showPerServing && widget.servings > 1) {
      return t.totalRecipe;
    }
    switch (basis?.trim().toLowerCase()) {
      case 'per_serving':
        return t.perServing;
      case 'per_100g':
        return '100g';
      case 'per_recipe':
        return t.totalRecipe;
      default:
        return null;
    }
  }

  String? _formatSourceLabel(String? source) {
    switch (source?.trim().toLowerCase()) {
      case 'tkpi':
        return 'TKPI';
      case 'usda':
        return 'USDA';
      case 'off':
        return 'OpenFoodFacts';
      case 'bpom_ocr':
        return 'BPOM';
      case 'ai_estimate':
        return 'AI';
      case 'manual':
        return 'Manual';
      default:
        return null;
    }
  }

  String? _formatConfidenceLabel(String? confidence) {
    switch (confidence?.trim().toLowerCase()) {
      case 'high':
        return 'High';
      case 'medium':
        return 'Medium';
      case 'low':
        return 'Low';
      default:
        return null;
    }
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
    final ext = AppThemeExtension.of(context);
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppSpacing.sm,
              height: AppSpacing.sm,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: AppTypography.caption1.copyWith(color: ext.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          amount,
          style: AppTypography.subheadlineEmphasized.copyWith(
            color: ext.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          percentage,
          style: AppTypography.caption2.copyWith(
            color: ext.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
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
    final ext = AppThemeExtension.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: AppTypography.caption1.copyWith(color: ext.textSecondary),
        ),
        Text(
          value,
          style: AppTypography.caption1Emphasized.copyWith(
            color: ext.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

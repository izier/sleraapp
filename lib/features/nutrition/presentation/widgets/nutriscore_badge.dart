import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';

/// Renders official Nutri-Score (A-E), NOVA group (1-4), and Eco-Score badges.
class NutriScoreBadge extends StatelessWidget {
  const NutriScoreBadge({
    super.key,
    required this.grade,
    this.size = NutriScoreSize.medium,
  });

  final String grade;
  final NutriScoreSize size;

  static Color getColor(String grade) {
    switch (grade.toLowerCase()) {
      case 'a':
        return AppColors.nutriScoreA;
      case 'b':
        return AppColors.nutriScoreB;
      case 'c':
        return AppColors.nutriScoreC;
      case 'd':
        return AppColors.nutriScoreD;
      case 'e':
        return AppColors.nutriScoreE;
      default:
        return AppColors.textTertiary;
    }
  }

  static Color _getTextColor(String grade, AppThemeExtension ext) {
    switch (grade.toLowerCase()) {
      case 'a':
      case 'b':
        return ext.successText;
      case 'c':
      case 'd':
        return ext.warningText;
      case 'e':
        return ext.errorText;
      default:
        return ext.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final cleanGrade = grade.toLowerCase();
    final color = getColor(cleanGrade);
    final labelColor = _getTextColor(cleanGrade, ext);
    final isLightFill =
        ThemeData.estimateBrightnessForColor(color) == Brightness.light;
    final letterColor = isLightFill
        ? AppColors.textPrimary
        : AppColors.textOnPrimary;
    final isCompact = size == NutriScoreSize.small;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? AppSpacing.xs6 : AppSpacing.sm,
        vertical: isCompact ? AppSpacing.xxs : AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: labelColor.withValues(alpha: 0.45), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs6,
              vertical: 1,
            ),
            decoration: BoxDecoration(
              color: color,
              borderRadius: AppRadius.xxsRadius,
            ),
            child: Text(
              cleanGrade.toUpperCase(),
              style:
                  (isCompact
                          ? AppTypography.caption2Emphasized
                          : AppTypography.caption1Emphasized)
                      .copyWith(
                        color: letterColor,
                        fontWeight: FontWeight.w800,
                      ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            'NUTRI-SCORE',
            style: AppTypography.caption2Emphasized.copyWith(
              color: labelColor,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

enum NutriScoreSize { small, medium, large }

/// NOVA Food Processing Classification Badge (1 = Unprocessed, 4 = Ultra-processed).
class NovaGroupBadge extends StatelessWidget {
  const NovaGroupBadge({super.key, required this.group});
  final int group;

  Color get _color {
    switch (group) {
      case 1:
        return AppColors.nutriScoreA;
      case 2:
        return AppColors.nutriScoreB;
      case 3:
        return AppColors.nutriScoreD;
      case 4:
        return AppColors.nutriScoreE;
      default:
        return AppColors.textTertiary;
    }
  }

  Color _textColor(AppThemeExtension ext) {
    switch (group) {
      case 1:
      case 2:
        return ext.successText;
      case 3:
        return ext.warningText;
      case 4:
        return ext.errorText;
      default:
        return ext.textSecondary;
    }
  }

  String get _label {
    switch (group) {
      case 1:
        return 'NOVA 1 • Unprocessed';
      case 2:
        return 'NOVA 2 • Culinary';
      case 3:
        return 'NOVA 3 • Processed';
      case 4:
        return 'NOVA 4 • Ultra-Processed';
      default:
        return 'NOVA $group';
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final textColor = _textColor(ext);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.14),
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: textColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppSpacing.xs6,
            height: AppSpacing.xs6,
            decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.xs6),
          Text(
            _label,
            style: AppTypography.caption2Emphasized.copyWith(color: textColor),
          ),
        ],
      ),
    );
  }
}

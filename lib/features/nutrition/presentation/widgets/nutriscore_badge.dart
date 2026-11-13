import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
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

  @override
  Widget build(BuildContext context) {
    final cleanGrade = grade.toLowerCase();
    final color = getColor(cleanGrade);
    final isCompact = size == NutriScoreSize.small;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 6 : 8,
        vertical: isCompact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: color.withValues(alpha: 0.6), width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              cleanGrade.toUpperCase(),
              style: AppTypography.caption2Emphasized.copyWith(
                color: AppColors.textOnPrimary,
                fontWeight: FontWeight.w900,
                fontSize: isCompact ? 10 : 12,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            'NUTRI-SCORE',
            style: AppTypography.caption2.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: isCompact ? 9 : 10,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: _color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: _color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            _label,
            style: AppTypography.caption2Emphasized.copyWith(
              color: _color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

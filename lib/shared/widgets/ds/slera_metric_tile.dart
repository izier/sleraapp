import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Compact KPI readout tile with mandatory `tabularFigures()` parity with Kalre's `MetricTile`.
class SleraMetricTile extends StatelessWidget {
  const SleraMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.sublabel,
    this.leading,
  });

  final String label;
  final String value;
  final String? sublabel;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ext.bgGrouped,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ext.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 5)],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption1Emphasized.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.title2Emphasized
                .copyWith(color: ext.textPrimary, letterSpacing: -0.6)
                .tabularFigures(),
          ),
          if (sublabel != null && sublabel!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              sublabel!,
              style: AppTypography.caption2
                  .copyWith(color: ext.textTertiary)
                  .tabularFigures(),
            ),
          ],
        ],
      ),
    );
  }
}

/// Horizontal macro progress meter matching Kalre's `MacroProgressBar`.
class SleraMacroBar extends StatelessWidget {
  const SleraMacroBar({
    super.key,
    required this.label,
    required this.valueLabel,
    required this.ratio,
    this.color = AppColors.primary,
  });

  final String label;
  final String valueLabel;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final clamped = ratio.isFinite ? ratio.clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: AppTypography.caption1Emphasized.copyWith(
                color: ext.textSecondary,
              ),
            ),
            Text(
              valueLabel,
              style: AppTypography.caption1Emphasized
                  .copyWith(color: ext.textPrimary)
                  .tabularFigures(),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: AppRadius.pillRadius,
          child: SizedBox(
            height: 7,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(color: ext.surfaceAltColor),
                ),
                FractionallySizedBox(
                  widthFactor: clamped,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: AppRadius.pillRadius,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../buttons/slera_icon_button.dart';

class AmountAdjuster extends StatelessWidget {
  const AmountAdjuster({
    super.key,
    required this.value,
    required this.unit,
    required this.onChanged,
    this.compact = false,
  });

  final double value;
  final String unit;
  final ValueChanged<double> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final btnSize = compact
        ? SleraIconButtonSize.small
        : SleraIconButtonSize.medium;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SleraIconButton.ghost(
          appIcon: AppIcons.removeCircle,
          size: btnSize,
          iconColor: ext.textSecondary,
          onPressed: value > 0
              ? () => onChanged((value - 0.25).clamp(0, 9999))
              : null,
        ),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? AppSpacing.sm : AppSpacing.base,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: ext.surfaceAltColor,
            borderRadius: AppRadius.xsRadius,
          ),
          child: Text(
            '${value % 1 == 0 ? value.toInt() : value.toStringAsFixed(2)} $unit',
            style:
                (compact
                        ? AppTypography.caption2Emphasized
                        : AppTypography.subheadlineEmphasized)
                    .copyWith(color: ext.textPrimary),
          ),
        ),
        SleraIconButton.ghost(
          appIcon: AppIcons.addCircle,
          size: btnSize,
          iconColor: ext.primaryText,
          onPressed: () => onChanged(value + 0.25),
        ),
      ],
    );
  }
}

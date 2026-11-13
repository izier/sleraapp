import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_typography.dart';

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
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(CupertinoIcons.minus_circle, size: compact ? 18 : 20),
          onPressed: value > 0
              ? () => onChanged((value - 0.25).clamp(0, 9999))
              : null,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? AppSpacing.xs : AppSpacing.sm,
            vertical: AppSpacing.xs / 2,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.xs),
          ),
          child: Text(
            '${value % 1 == 0 ? value.toInt() : value.toStringAsFixed(2)} $unit',
            style:
                (compact
                        ? AppTypography.caption2Emphasized
                        : AppTypography.labelMedium)
                    .copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        IconButton(
          icon: Icon(CupertinoIcons.plus_circle, size: compact ? 18 : 20),
          onPressed: () => onChanged(value + 0.25),
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }
}

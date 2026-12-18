import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_typography.dart';

class SleraSegmentedOption<T> {
  const SleraSegmentedOption({
    required this.value,
    required this.label,
    this.icon,
    this.semanticLabel,
  });

  final T value;
  final String label;
  final Widget? icon;
  final String? semanticLabel;
}

/// Sliding-pill iOS segmented control.
class SleraSegmentedControl<T> extends StatelessWidget {
  const SleraSegmentedControl({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.compact = false,
    this.expand = false,
  });

  final List<SleraSegmentedOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;
  final bool compact;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final row = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (final opt in options)
          _buildSegment(
            context: context,
            opt: opt,
            selected: opt.value == value,
            ext: ext,
            isDark: isDark,
          ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: ext.surfaceAltColor,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: ext.borderHairline),
      ),
      child: expand
          ? row
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: row,
            ),
    );
  }

  Widget _buildSegment({
    required BuildContext context,
    required SleraSegmentedOption<T> opt,
    required bool selected,
    required AppThemeExtension ext,
    required bool isDark,
  }) {
    final item = Semantics(
      button: true,
      selected: selected,
      label: opt.semanticLabel ?? opt.label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          onTap: selected ? null : () => onChanged(opt.value),
          child: AnimatedContainer(
            duration: AppAnimations.resolve(context, AppAnimations.fast),
            curve: AppAnimations.springCurve,
            constraints: BoxConstraints(
              minHeight: compact ? 32 : 36,
              minWidth: compact ? 38 : 44,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 14,
              vertical: compact ? 4 : 6,
            ),
            decoration: BoxDecoration(
              color: selected ? ext.surfaceElevatedColor : AppColors.transparent,
              borderRadius: AppRadius.pillRadius,
              boxShadow: selected && !isDark
                  ? [
                      BoxShadow(
                        color: AppColors.black.withValues(alpha: 0.08),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (opt.icon != null) ...[
                  IconTheme(
                    data: IconThemeData(
                      size: 14,
                      color: selected ? ext.textPrimary : ext.textSecondary,
                    ),
                    child: opt.icon!,
                  ),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    opt.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: (compact
                            ? AppTypography.caption1Emphasized
                            : AppTypography.footnoteEmphasized)
                        .copyWith(
                      color: selected ? ext.textPrimary : ext.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (expand) return Expanded(child: item);
    return item;
  }
}

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_shadows.dart';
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

/// Liquid Native v3.0 segmented control with a physically gliding elevated
/// capsule thumb.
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
    final selectedIndex = options.indexWhere((o) => o.value == value);
    final safeIndex = selectedIndex < 0 ? 0 : selectedIndex;
    final duration = AppAnimations.resolve(context, AppAnimations.base);
    final segHeight = compact ? 30.0 : 34.0;
    final hPad = compact ? 10.0 : 14.0;

    final thumbShadows =
        isDark ? AppShadows.tabThumbDark : AppShadows.tabThumbLight;

    if (expand && options.isNotEmpty) {
      final alignmentX = options.length <= 1
          ? 0.0
          : -1.0 + (2.0 * safeIndex / (options.length - 1));

      return Container(
        constraints: BoxConstraints(minHeight: segHeight + 6),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: ext.glassBg,
          borderRadius: AppRadius.pillRadius,
          border: Border.all(color: ext.glassBorder, width: 0.9),
        ),
        child: IntrinsicHeight(
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedAlign(
                  duration: duration,
                  curve: AppAnimations.springCurve,
                  alignment: Alignment(alignmentX, 0),
                  child: FractionallySizedBox(
                    widthFactor: 1 / options.length,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: ext.surfaceElevatedColor.withValues(
                          alpha: isDark ? 0.88 : 0.92,
                        ),
                        borderRadius: AppRadius.pillRadius,
                        border: Border.all(
                          color: isDark ? ext.glassBorder : ext.borderHairline,
                          width: 0.7,
                        ),
                        boxShadow: thumbShadows,
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final opt in options)
                    Expanded(
                      child: _SegmentButton<T>(
                        opt: opt,
                        selected: opt.value == value,
                        compact: compact,
                        height: segHeight,
                        horizontalPadding: hPad,
                        ext: ext,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onChanged(opt.value);
                        },
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    // Non-expanded equal-width intrinsic gliding pill control
    if (options.isNotEmpty) {
      return Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: ext.glassBg,
          borderRadius: AppRadius.pillRadius,
          border: Border.all(color: ext.glassBorder, width: 0.9),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: IntrinsicWidth(
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedAlign(
                    duration: duration,
                    curve: AppAnimations.springCurve,
                    alignment: Alignment(
                      options.length <= 1
                          ? 0.0
                          : -1.0 + (2.0 * safeIndex / (options.length - 1)),
                      0,
                    ),
                    child: FractionallySizedBox(
                      widthFactor: 1 / options.length,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: ext.surfaceElevatedColor,
                          borderRadius: AppRadius.pillRadius,
                          boxShadow: thumbShadows,
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final opt in options)
                      Expanded(
                        child: _SegmentButton<T>(
                          opt: opt,
                          selected: opt.value == value,
                          compact: compact,
                          height: segHeight,
                          horizontalPadding: hPad,
                          ext: ext,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onChanged(opt.value);
                          },
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _SegmentButton<T> extends StatelessWidget {
  const _SegmentButton({
    required this.opt,
    required this.selected,
    required this.compact,
    required this.height,
    required this.horizontalPadding,
    required this.ext,
    required this.onTap,
  });

  final SleraSegmentedOption<T> opt;
  final bool selected;
  final bool compact;
  final double height;
  final double horizontalPadding;
  final AppThemeExtension ext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fgColor = selected ? ext.textPrimary : ext.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: opt.semanticLabel ?? opt.label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          splashColor: AppColors.transparent,
          highlightColor: AppColors.transparent,
          onTap: selected ? null : onTap,
          child: Container(
            constraints: BoxConstraints(
              minHeight: height,
              minWidth: compact ? 38 : 44,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: compact ? 4 : 6,
            ),
            alignment: Alignment.center,
            child: AnimatedDefaultTextStyle(
              duration: AppAnimations.resolve(context, AppAnimations.fast),
              curve: AppAnimations.springCurve,
              style: (compact
                      ? AppTypography.caption1Emphasized
                      : AppTypography.footnoteEmphasized)
                  .copyWith(color: fgColor),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (opt.icon != null) ...[
                    IconTheme(
                      data: IconThemeData(size: 14, color: fgColor),
                      child: opt.icon!,
                    ),
                    const SizedBox(width: 5),
                  ],
                  Flexible(
                    child: Text(
                      opt.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

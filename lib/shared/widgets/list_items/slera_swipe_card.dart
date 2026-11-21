import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Visual configuration for a swipe-to-reveal action behind [SleraSwipeCard].
class SleraSwipeAction {
  const SleraSwipeAction({
    required this.backgroundColor,
    required this.icon,
    this.label,
    this.selected = false,
    this.foregroundColor = AppColors.textOnDark,
    this.tooltip,
  });

  final Color backgroundColor;
  final AppIconPair icon;
  final String? label;
  final bool selected;
  final Color foregroundColor;
  final String? tooltip;
}

/// Harmonized swipe-to-reveal container whose reveal track is clipped to the
/// same squircle geometry as [SleraCard] and keeps item spacing outside the
/// swipeable bounds so backgrounds never overhang or misalign.
class SleraSwipeCard extends StatelessWidget {
  const SleraSwipeCard({
    super.key,
    required this.dismissKey,
    required this.child,
    this.startToEndAction,
    this.endToStartAction,
    this.confirmDismiss,
    this.onDismissed,
    this.enabled = true,
    this.borderRadius = AppRadius.card,
    this.margin = const EdgeInsets.only(bottom: AppSpacing.sm),
  });

  final Key dismissKey;
  final Widget child;
  final SleraSwipeAction? startToEndAction;
  final SleraSwipeAction? endToStartAction;
  final ConfirmDismissCallback? confirmDismiss;
  final DismissDirectionCallback? onDismissed;
  final bool enabled;
  final double borderRadius;
  final EdgeInsetsGeometry margin;

  DismissDirection? get _direction {
    if (!enabled) return null;
    if (startToEndAction != null && endToStartAction != null) {
      return DismissDirection.horizontal;
    }
    if (startToEndAction != null) return DismissDirection.startToEnd;
    if (endToStartAction != null) return DismissDirection.endToStart;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final direction = _direction;
    if (direction == null) {
      return Padding(padding: margin, child: child);
    }

    final shape = SleraShapes.card(radius: borderRadius);

    return Padding(
      padding: margin,
      child: RepaintBoundary(
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: shape),
          child: Dismissible(
            key: dismissKey,
            direction: direction,
            confirmDismiss: confirmDismiss,
            onDismissed: onDismissed,
            background: startToEndAction != null
                ? _buildTrack(
                    action: startToEndAction!,
                    shape: shape,
                    isStartToEnd: true,
                  )
                : const SizedBox.shrink(),
            secondaryBackground: endToStartAction != null
                ? _buildTrack(
                    action: endToStartAction!,
                    shape: shape,
                    isStartToEnd: false,
                  )
                : null,
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _buildTrack({
    required SleraSwipeAction action,
    required ShapeBorder shape,
    required bool isStartToEnd,
  }) {
    final iconWidget = AppIcon(
      action.icon,
      selected: action.selected,
      color: action.foregroundColor,
      size: AppIconSize.nav,
    );
    final labelWidget = action.label != null
        ? Text(
            action.label!,
            style: AppTypography.subheadlineEmphasized.copyWith(
              color: action.foregroundColor,
            ),
          )
        : null;

    return Semantics(
      label: action.tooltip ?? action.label,
      child: DecoratedBox(
        decoration: ShapeDecoration(color: action.backgroundColor, shape: shape),
        child: Align(
          alignment: isStartToEnd
              ? AlignmentDirectional.centerStart
              : AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: isStartToEnd
                  ? [
                      iconWidget,
                      if (labelWidget != null) ...[
                        const SizedBox(width: AppSpacing.sm),
                        labelWidget,
                      ],
                    ]
                  : [
                      if (labelWidget != null) ...[
                        labelWidget,
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      iconWidget,
                    ],
            ),
          ),
        ),
      ),
    );
  }
}

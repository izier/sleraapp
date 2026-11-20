import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';

enum SleraIconButtonVariant { tonal, filled, outlined, ghost }

enum SleraIconButtonSize {
  small(36.0, 18.0),
  medium(44.0, 20.0),
  large(50.0, 24.0),
  searchBar(56.0, 22.0);

  const SleraIconButtonSize(this.dimension, this.iconSize);
  final double dimension;
  final double iconSize;
}

/// Canonical tactile icon button for Slera.
/// Accepts either semantic [appIcon] (`AppIconPair`) or fallback [icon] (`IconData`).
class SleraIconButton extends StatelessWidget {
  const SleraIconButton({
    super.key,
    this.icon,
    this.appIcon,
    this.selected = false,
    required this.onPressed,
    this.variant = SleraIconButtonVariant.tonal,
    this.size = SleraIconButtonSize.medium,
    this.tooltip,
    this.hasBadge = false,
    this.badgeColor,
    this.color,
    this.iconColor,
  }) : assert(icon != null || appIcon != null, 'Provide icon or appIcon');

  const SleraIconButton.tonal({
    super.key,
    this.icon,
    this.appIcon,
    this.selected = false,
    required this.onPressed,
    this.size = SleraIconButtonSize.medium,
    this.tooltip,
    this.hasBadge = false,
    this.badgeColor,
    this.color,
    this.iconColor,
  }) : variant = SleraIconButtonVariant.tonal,
       assert(icon != null || appIcon != null, 'Provide icon or appIcon');

  const SleraIconButton.filled({
    super.key,
    this.icon,
    this.appIcon,
    this.selected = false,
    required this.onPressed,
    this.size = SleraIconButtonSize.medium,
    this.tooltip,
    this.hasBadge = false,
    this.badgeColor,
    this.color,
    this.iconColor,
  }) : variant = SleraIconButtonVariant.filled,
       assert(icon != null || appIcon != null, 'Provide icon or appIcon');

  const SleraIconButton.outlined({
    super.key,
    this.icon,
    this.appIcon,
    this.selected = false,
    required this.onPressed,
    this.size = SleraIconButtonSize.medium,
    this.tooltip,
    this.hasBadge = false,
    this.badgeColor,
    this.color,
    this.iconColor,
  }) : variant = SleraIconButtonVariant.outlined,
       assert(icon != null || appIcon != null, 'Provide icon or appIcon');

  const SleraIconButton.ghost({
    super.key,
    this.icon,
    this.appIcon,
    this.selected = false,
    required this.onPressed,
    this.size = SleraIconButtonSize.medium,
    this.tooltip,
    this.hasBadge = false,
    this.badgeColor,
    this.color,
    this.iconColor,
  }) : variant = SleraIconButtonVariant.ghost,
       assert(icon != null || appIcon != null, 'Provide icon or appIcon');

  final IconData? icon;
  final AppIconPair? appIcon;
  final bool selected;
  final VoidCallback? onPressed;
  final SleraIconButtonVariant variant;
  final SleraIconButtonSize size;
  final String? tooltip;
  final bool hasBadge;
  final Color? badgeColor;
  final Color? color;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isEnabled = onPressed != null;

    final Color effectiveBg;
    final Color effectiveFg;
    var borderSide = BorderSide.none;

    switch (variant) {
      case SleraIconButtonVariant.tonal:
        effectiveBg = color ?? ext.surfaceAltColor;
        effectiveFg = iconColor ?? ext.textPrimary;
        borderSide = BorderSide(color: ext.borderHairline, width: 0.6);
        break;
      case SleraIconButtonVariant.filled:
        effectiveBg = color ?? AppColors.primary;
        effectiveFg = iconColor ?? AppColors.textOnPrimary;
        break;
      case SleraIconButtonVariant.outlined:
        effectiveBg = color ?? AppColors.transparent;
        effectiveFg = iconColor ?? ext.textPrimary;
        borderSide = BorderSide(color: ext.borderHairline, width: 1.0);
        break;
      case SleraIconButtonVariant.ghost:
        effectiveBg = color ?? AppColors.transparent;
        effectiveFg = iconColor ?? ext.textSecondary;
        break;
    }

    final resolvedIconColor = isEnabled
        ? effectiveFg
        : effectiveFg.withValues(alpha: 0.4);

    Widget button = Center(
      widthFactor: 1.0,
      heightFactor: 1.0,
      child: SizedBox.square(
        dimension: size.dimension,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Material(
                color: isEnabled || effectiveBg == AppColors.transparent
                    ? effectiveBg
                    : effectiveBg.withValues(alpha: 0.5),
                shape: CircleBorder(side: borderSide),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: isEnabled
                      ? () {
                          HapticFeedback.lightImpact();
                          onPressed!();
                        }
                      : null,
                  customBorder: const CircleBorder(),
                  splashColor: AppColors.primary.withValues(alpha: 0.12),
                  highlightColor: AppColors.primary.withValues(alpha: 0.08),
                  child: Center(
                    child: appIcon != null
                        ? AppIcon(
                            appIcon!,
                            selected: selected,
                            size: size.iconSize,
                            color: resolvedIconColor,
                          )
                        : Icon(
                            icon,
                            size: size.iconSize,
                            color: resolvedIconColor,
                          ),
                  ),
                ),
              ),
            ),
            if (hasBadge)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: badgeColor ?? AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: ext.bgColor, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      button = Tooltip(
        message: tooltip!,
        waitDuration: AppAnimations.tooltipWait,
        child: button,
      );
    }

    return button;
  }
}

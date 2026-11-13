import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';

enum SleraIconButtonVariant {
  tonal,
  filled,
  outlined,
  ghost,
}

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
/// Built strictly with design tokens and Cupertino/Material adaptive styling.
class SleraIconButton extends StatelessWidget {
  const SleraIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.variant = SleraIconButtonVariant.tonal,
    this.size = SleraIconButtonSize.medium,
    this.tooltip,
    this.hasBadge = false,
    this.badgeColor,
    this.color,
    this.iconColor,
  });

  const SleraIconButton.tonal({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = SleraIconButtonSize.medium,
    this.tooltip,
    this.hasBadge = false,
    this.badgeColor,
    this.color,
    this.iconColor,
  }) : variant = SleraIconButtonVariant.tonal;

  const SleraIconButton.filled({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = SleraIconButtonSize.medium,
    this.tooltip,
    this.hasBadge = false,
    this.badgeColor,
    this.color,
    this.iconColor,
  }) : variant = SleraIconButtonVariant.filled;

  const SleraIconButton.outlined({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = SleraIconButtonSize.medium,
    this.tooltip,
    this.hasBadge = false,
    this.badgeColor,
    this.color,
    this.iconColor,
  }) : variant = SleraIconButtonVariant.outlined;

  const SleraIconButton.ghost({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = SleraIconButtonSize.medium,
    this.tooltip,
    this.hasBadge = false,
    this.badgeColor,
    this.color,
    this.iconColor,
  }) : variant = SleraIconButtonVariant.ghost;

  final IconData icon;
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEnabled = onPressed != null;

    final Color effectiveBg;
    final Color effectiveFg;
    Border? border;

    switch (variant) {
      case SleraIconButtonVariant.tonal:
        effectiveBg = color ??
            (isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt);
        effectiveFg = iconColor ?? theme.colorScheme.onSurface;
        border = Border.all(
          color: theme.colorScheme.outlineVariant.withValues(
            alpha: isDark ? 0.15 : 0.35,
          ),
          width: 0.8,
        );
        break;
      case SleraIconButtonVariant.filled:
        effectiveBg = color ?? AppColors.primary;
        effectiveFg = iconColor ?? AppColors.textOnPrimary;
        break;
      case SleraIconButtonVariant.outlined:
        effectiveBg = color ?? AppColors.transparent;
        effectiveFg = iconColor ?? theme.colorScheme.onSurface;
        border = Border.all(
          color: theme.colorScheme.outlineVariant.withValues(
            alpha: isDark ? 0.25 : 0.5,
          ),
          width: 1.0,
        );
        break;
      case SleraIconButtonVariant.ghost:
        effectiveBg = color ?? AppColors.transparent;
        effectiveFg = iconColor ?? theme.colorScheme.onSurfaceVariant;
        break;
    }

    Widget button = Material(
      color: isEnabled ? effectiveBg : effectiveBg.withValues(alpha: 0.5),
      borderRadius: AppRadius.buttonRadius,
      child: InkWell(
        onTap: isEnabled
            ? () {
                HapticFeedback.lightImpact();
                onPressed!();
              }
            : null,
        borderRadius: AppRadius.buttonRadius,
        splashColor: AppColors.primary.withValues(alpha: 0.12),
        highlightColor: AppColors.primary.withValues(alpha: 0.08),
        child: Container(
          width: size.dimension,
          height: size.dimension,
          decoration: BoxDecoration(
            borderRadius: AppRadius.buttonRadius,
            border: border,
          ),
          alignment: Alignment.center,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Icon(
                icon,
                size: size.iconSize,
                color: isEnabled ? effectiveFg : effectiveFg.withValues(alpha: 0.4),
              ),
              if (hasBadge)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: badgeColor ?? AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.scaffoldBackgroundColor,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      button = Tooltip(
        message: tooltip!,
        waitDuration: const Duration(milliseconds: 500),
        child: button,
      );
    }

    return button;
  }
}

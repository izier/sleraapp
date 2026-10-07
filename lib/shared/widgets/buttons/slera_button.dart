import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Style variants for [SleraButton].
enum SleraButtonVariant {
  /// High-emphasis primary action (Brand `#FF383C`, white label).
  filled,

  /// Medium-emphasis action (tinted background, high-contrast label).
  tonal,

  /// Outlined action with hairline border.
  outlined,

  /// Low-emphasis text/ghost action with transparent background.
  ghost,

  /// High-priority destructive action (Crimson `#C4261D`, white label).
  destructive,
}

/// Size specifications for [SleraButton].
/// Note: Every size strictly respects the 48dp minimum kitchen touch target.
enum SleraButtonSize {
  /// Visual height 36dp (expanded with hit-target padding to 48dp).
  small,

  /// Visual height 48dp (standard touch target).
  regular,

  /// Visual height 54dp (prominent primary CTA).
  large,
}

/// The unified button component for Slera.
///
/// Features:
/// - Continuous capsule geometry (`StadiumBorder`).
/// - Calibrated spring press physics (damping 0.90, zero overshoot/slop).
/// - Tactile haptic feedback (`HapticFeedback.lightImpact`).
/// - Guaranteed ≥48dp culinary hit target bounding box.
/// - Built-in native loading state (`isLoading`).
class SleraButton extends StatefulWidget {
  const SleraButton({
    super.key,
    required this.onPressed,
    this.label,
    this.child,
    this.variant = SleraButtonVariant.filled,
    this.size = SleraButtonSize.regular,
    this.icon,
    this.isTrailingIcon = false,
    this.isLoading = false,
    this.width,
    this.backgroundColor,
    this.foregroundColor,
    this.padding,
    this.semanticLabel,
  }) : assert(
         label != null || child != null,
         'Either label or child must be provided to SleraButton',
       );

  /// Convenient constructor for a filled button.
  const SleraButton.filled({
    super.key,
    required this.onPressed,
    this.label,
    this.child,
    this.size = SleraButtonSize.regular,
    this.icon,
    this.isTrailingIcon = false,
    this.isLoading = false,
    this.width,
    this.backgroundColor,
    this.foregroundColor,
    this.padding,
    this.semanticLabel,
  })  : variant = SleraButtonVariant.filled,
        assert(
          label != null || child != null,
          'Either label or child must be provided to SleraButton',
        );

  /// Convenient constructor for a tonal button.
  const SleraButton.tonal({
    super.key,
    required this.onPressed,
    this.label,
    this.child,
    this.size = SleraButtonSize.regular,
    this.icon,
    this.isTrailingIcon = false,
    this.isLoading = false,
    this.width,
    this.backgroundColor,
    this.foregroundColor,
    this.padding,
    this.semanticLabel,
  })  : variant = SleraButtonVariant.tonal,
        assert(
          label != null || child != null,
          'Either label or child must be provided to SleraButton',
        );

  /// Convenient constructor for an outlined button.
  const SleraButton.outlined({
    super.key,
    required this.onPressed,
    this.label,
    this.child,
    this.size = SleraButtonSize.regular,
    this.icon,
    this.isTrailingIcon = false,
    this.isLoading = false,
    this.width,
    this.backgroundColor,
    this.foregroundColor,
    this.padding,
    this.semanticLabel,
  })  : variant = SleraButtonVariant.outlined,
        assert(
          label != null || child != null,
          'Either label or child must be provided to SleraButton',
        );

  /// Convenient constructor for a ghost button.
  const SleraButton.ghost({
    super.key,
    required this.onPressed,
    this.label,
    this.child,
    this.size = SleraButtonSize.regular,
    this.icon,
    this.isTrailingIcon = false,
    this.isLoading = false,
    this.width,
    this.backgroundColor,
    this.foregroundColor,
    this.padding,
    this.semanticLabel,
  })  : variant = SleraButtonVariant.ghost,
        assert(
          label != null || child != null,
          'Either label or child must be provided to SleraButton',
        );

  /// Convenient constructor for a destructive button.
  const SleraButton.destructive({
    super.key,
    required this.onPressed,
    this.label,
    this.child,
    this.size = SleraButtonSize.regular,
    this.icon,
    this.isTrailingIcon = false,
    this.isLoading = false,
    this.width,
    this.backgroundColor,
    this.foregroundColor,
    this.padding,
    this.semanticLabel,
  })  : variant = SleraButtonVariant.destructive,
        assert(
          label != null || child != null,
          'Either label or child must be provided to SleraButton',
        );

  final VoidCallback? onPressed;
  final String? label;
  final Widget? child;
  final SleraButtonVariant variant;
  final SleraButtonSize size;
  final Widget? icon;
  final bool isTrailingIcon;
  final bool isLoading;
  final double? width;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final EdgeInsetsGeometry? padding;
  final String? semanticLabel;

  @override
  State<SleraButton> createState() => _SleraButtonState();
}

class _SleraButtonState extends State<SleraButton> {
  bool _isPressed = false;

  bool get _isEnabled => widget.onPressed != null && !widget.isLoading;

  void _handleTapDown(TapDownDetails details) {
    if (!_isEnabled) return;
    HapticFeedback.lightImpact();
    setState(() => _isPressed = true);
  }

  void _handleTapUp(TapUpDetails details) {
    if (!_isEnabled) return;
    setState(() => _isPressed = false);
  }

  void _handleTapCancel() {
    if (!_isEnabled) return;
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final colors = _resolveColors(isDark);
    final metrics = _resolveMetrics();

    final scale = _isPressed ? 0.97 : 1.0;

    Widget content = widget.child ??
        Text(
          widget.label!,
          style: metrics.textStyle.copyWith(
            color: colors.foreground,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );

    if (widget.isLoading) {
      content = SizedBox(
        height: metrics.visualHeight,
        child: Center(
          child: CupertinoActivityIndicator(
            radius: widget.size == SleraButtonSize.small ? 7 : 9,
            color: colors.foreground,
          ),
        ),
      );
    } else if (widget.icon != null) {
      final iconWidget = IconTheme(
        data: IconThemeData(
          color: colors.foreground,
          size: metrics.iconSize,
        ),
        child: widget.icon!,
      );

      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (!widget.isTrailingIcon) ...[
            iconWidget,
            SizedBox(width: metrics.iconSpacing),
          ],
          Flexible(child: content),
          if (widget.isTrailingIcon) ...[
            SizedBox(width: metrics.iconSpacing),
            iconWidget,
          ],
        ],
      );
    }

    final effectivePadding = widget.padding ?? metrics.padding;

    Widget visualButton = AnimatedContainer(
      duration: AppAnimations.pressDuration,
      curve: AppAnimations.springCurve,
      height: metrics.visualHeight,
      padding: effectivePadding,
      decoration: ShapeDecoration(
        color: colors.background,
        shape: StadiumBorder(
          side: colors.border ?? BorderSide.none,
        ),
      ),
      child: Center(
        child: content,
      ),
    );

    // Apply spring scale on press
    Widget interactive = AnimatedScale(
      scale: scale,
      duration: AppAnimations.pressDuration,
      curve: AppAnimations.springCurve,
      child: visualButton,
    );

    // Enforce kitchen touch target (≥48x48)
    interactive = ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: AppSpacing.hitTarget,
        minHeight: AppSpacing.hitTarget,
      ),
      child: Center(child: interactive),
    );

    if (widget.width != null) {
      interactive = SizedBox(
        width: widget.width,
        child: interactive,
      );
    }

    final buttonSemantics = Semantics(
      button: true,
      enabled: _isEnabled,
      label: widget.semanticLabel ?? widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: _isEnabled ? widget.onPressed : null,
        child: interactive,
      ),
    );

    if (!_isEnabled) {
      return Opacity(
        opacity: 0.40,
        child: buttonSemantics,
      );
    }

    return buttonSemantics;
  }

  _ButtonColors _resolveColors(bool isDark) {
    if (widget.backgroundColor != null || widget.foregroundColor != null) {
      return _ButtonColors(
        background: widget.backgroundColor ?? AppColors.primary,
        foreground: widget.foregroundColor ?? AppColors.textOnPrimary,
      );
    }

    switch (widget.variant) {
      case SleraButtonVariant.filled:
        return const _ButtonColors(
          background: AppColors.primary,
          foreground: AppColors.textOnPrimary,
        );

      case SleraButtonVariant.tonal:
        return _ButtonColors(
          background: isDark ? const Color(0x28FF383C) : AppColors.primarySurface,
          foreground: isDark ? AppColors.primaryLight : AppColors.primaryText,
        );

      case SleraButtonVariant.outlined:
        return _ButtonColors(
          background: Colors.transparent,
          foreground: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          border: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 1.0,
          ),
        );

      case SleraButtonVariant.ghost:
        return _ButtonColors(
          background: Colors.transparent,
          foreground: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
        );

      case SleraButtonVariant.destructive:
        return const _ButtonColors(
          background: AppColors.error,
          foreground: AppColors.textOnPrimary,
        );
    }
  }

  _ButtonMetrics _resolveMetrics() {
    switch (widget.size) {
      case SleraButtonSize.small:
        return const _ButtonMetrics(
          visualHeight: 36.0,
          padding: EdgeInsets.symmetric(horizontal: 14.0),
          textStyle: TextStyle(
            fontSize: 14.0,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
          iconSize: 16.0,
          iconSpacing: 6.0,
        );

      case SleraButtonSize.regular:
        return const _ButtonMetrics(
          visualHeight: 48.0,
          padding: EdgeInsets.symmetric(horizontal: 20.0),
          textStyle: TextStyle(
            fontSize: 16.0,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          iconSize: 18.0,
          iconSpacing: 8.0,
        );

      case SleraButtonSize.large:
        return const _ButtonMetrics(
          visualHeight: 54.0,
          padding: EdgeInsets.symmetric(horizontal: 24.0),
          textStyle: AppTypography.buttonLarge,
          iconSize: 20.0,
          iconSpacing: 8.0,
        );
    }
  }
}

class _ButtonColors {
  const _ButtonColors({
    required this.background,
    required this.foreground,
    this.border,
  });

  final Color background;
  final Color foreground;
  final BorderSide? border;
}

class _ButtonMetrics {
  const _ButtonMetrics({
    required this.visualHeight,
    required this.padding,
    required this.textStyle,
    required this.iconSize,
    required this.iconSpacing,
  });

  final double visualHeight;
  final EdgeInsetsGeometry padding;
  final TextStyle textStyle;
  final double iconSize;
  final double iconSpacing;
}

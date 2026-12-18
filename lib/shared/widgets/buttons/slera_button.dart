import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../loading/loading_widgets.dart';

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
  }) : variant = SleraButtonVariant.filled,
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
  }) : variant = SleraButtonVariant.tonal,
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
  }) : variant = SleraButtonVariant.outlined,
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
  }) : variant = SleraButtonVariant.ghost,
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
  }) : variant = SleraButtonVariant.destructive,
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
  bool get _isDisabled => widget.onPressed == null && !widget.isLoading;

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
    final ext = AppThemeExtension.of(context);

    final colors = _resolveColors(ext);
    final metrics = _resolveMetrics();

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final pressDuration = AppAnimations.resolve(
      context,
      AppAnimations.pressDuration,
    );
    final scale = (_isPressed && !reduceMotion) ? 0.97 : 1.0;

    Widget content =
        widget.child ??
        Text(
          widget.label!,
          style: metrics.textStyle.copyWith(color: colors.foreground),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );

    if (widget.isLoading) {
      content = SizedBox(
        height: metrics.visualHeight,
        child: Center(
          child: AppleLoadingIndicator.small(color: colors.foreground),
        ),
      );
    } else if (widget.icon != null) {
      final iconWidget = IconTheme(
        data: IconThemeData(color: colors.foreground, size: metrics.iconSize),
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

    final effectiveWidthFactor = widget.width != null ? null : 1.0;

    Widget visualButton = AnimatedContainer(
      duration: pressDuration,
      curve: AppAnimations.springCurve,
      height: metrics.visualHeight,
      padding: effectivePadding,
      decoration: ShapeDecoration(
        color: colors.background,
        shape: StadiumBorder(side: colors.border ?? BorderSide.none),
      ),
      child: Center(
        widthFactor: effectiveWidthFactor,
        heightFactor: 1.0,
        child: DefaultTextStyle.merge(
          style: metrics.textStyle.copyWith(color: colors.foreground),
          child: content,
        ),
      ),
    );

    // Apply spring scale on press
    Widget interactive = AnimatedScale(
      scale: scale,
      duration: pressDuration,
      curve: AppAnimations.springCurve,
      child: visualButton,
    );

    // Enforce kitchen touch target (≥48x48)
    interactive = ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: AppSpacing.hitTarget,
        minHeight: AppSpacing.hitTarget,
      ),
      child: Center(
        widthFactor: effectiveWidthFactor,
        heightFactor: 1.0,
        child: interactive,
      ),
    );

    if (widget.width != null) {
      interactive = SizedBox(width: widget.width, child: interactive);
    }

    final buttonSemantics = Semantics(
      button: true,
      enabled: _isEnabled,
      label: widget.semanticLabel ?? (widget.isLoading ? widget.label : null),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: _isEnabled ? widget.onPressed : null,
        child: interactive,
      ),
    );

    if (_isDisabled) {
      return Opacity(opacity: 0.40, child: buttonSemantics);
    }

    return buttonSemantics;
  }

  _ButtonColors _resolveColors(AppThemeExtension ext) {
    Color defaultBg;
    Color defaultFg;
    BorderSide? defaultBorder;
    switch (widget.variant) {
      case SleraButtonVariant.filled:
        defaultBg = AppColors.primary;
        defaultFg = AppColors.textOnPrimary;
        break;

      case SleraButtonVariant.tonal:
        defaultBg = ext.surfaceAltColor;
        defaultFg = ext.textPrimary;
        defaultBorder = BorderSide(color: ext.borderHairline, width: 0.6);
        break;

      case SleraButtonVariant.outlined:
        defaultBg = AppColors.transparent;
        defaultFg = ext.textPrimary;
        defaultBorder = BorderSide(color: ext.borderHairline, width: 1.0);
        break;

      case SleraButtonVariant.ghost:
        defaultBg = AppColors.transparent;
        defaultFg = ext.textPrimary;
        break;

      case SleraButtonVariant.destructive:
        defaultBg = AppColors.error;
        defaultFg = AppColors.textOnPrimary;
        break;
    }

    return _ButtonColors(
      background: widget.backgroundColor ?? defaultBg,
      foreground: widget.foregroundColor ?? defaultFg,
      border: defaultBorder,
    );
  }

  _ButtonMetrics _resolveMetrics() {
    switch (widget.size) {
      case SleraButtonSize.small:
        return const _ButtonMetrics(
          visualHeight: 36.0,
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.chipHorizontal),
          textStyle: AppTypography.buttonSmall,
          iconSize: AppIconSize.inline,
          iconSpacing: AppSpacing.xs6,
        );

      case SleraButtonSize.regular:
        return const _ButtonMetrics(
          visualHeight: AppSpacing.hitTarget,
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md20),
          textStyle: AppTypography.buttonMedium,
          iconSize: AppIconSize.control,
          iconSpacing: AppSpacing.sm,
        );

      case SleraButtonSize.large:
        return const _ButtonMetrics(
          visualHeight: 54.0,
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          textStyle: AppTypography.buttonLarge,
          iconSize: AppIconSize.control,
          iconSpacing: AppSpacing.sm,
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

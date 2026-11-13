import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';

/// Style variants for [SleraCard].
enum SleraCardVariant {
  /// Standard opaque culinary card with 0.5px hairline border and warm luminance separation.
  elevated,

  /// Flat card utilizing subtle neutral tint surface without border.
  filled,

  /// Transparent card with crisp hairline outline.
  outlined,

  /// Culinary tonal card tinted with subtle brand red.
  tonal,
}

/// The unified container card for Slera.
///
/// Complies strictly with the "No AI Slop" design standard:
/// - Opaque culinary surfaces (no unneeded glassmorphism/blur over scroll lists).
/// - Continuous squircle curvature (`SleraShapes.card`).
/// - 0.5px hairline culinary border.
/// - Tactile 0.985 micro-spring physics and haptics when interactive.
class SleraCard extends StatefulWidget {
  const SleraCard({
    super.key,
    required this.child,
    this.variant = SleraCardVariant.elevated,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadding),
    this.margin,
    this.borderRadius = AppRadius.card,
    this.color,
    this.borderColor,
    this.clipBehavior = Clip.antiAlias,
    this.width,
    this.height,
  });

  /// Convenient constructor for an elevated card.
  const SleraCard.elevated({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadding),
    this.margin,
    this.borderRadius = AppRadius.card,
    this.color,
    this.borderColor,
    this.clipBehavior = Clip.antiAlias,
    this.width,
    this.height,
  }) : variant = SleraCardVariant.elevated;

  /// Convenient constructor for a filled card.
  const SleraCard.filled({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadding),
    this.margin,
    this.borderRadius = AppRadius.card,
    this.color,
    this.borderColor,
    this.clipBehavior = Clip.antiAlias,
    this.width,
    this.height,
  }) : variant = SleraCardVariant.filled;

  /// Convenient constructor for an outlined card.
  const SleraCard.outlined({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadding),
    this.margin,
    this.borderRadius = AppRadius.card,
    this.color,
    this.borderColor,
    this.clipBehavior = Clip.antiAlias,
    this.width,
    this.height,
  }) : variant = SleraCardVariant.outlined;

  /// Convenient constructor for a tonal card.
  const SleraCard.tonal({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadding),
    this.margin,
    this.borderRadius = AppRadius.card,
    this.color,
    this.borderColor,
    this.clipBehavior = Clip.antiAlias,
    this.width,
    this.height,
  }) : variant = SleraCardVariant.tonal;

  final Widget child;
  final SleraCardVariant variant;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? color;
  final Color? borderColor;
  final Clip clipBehavior;
  final double? width;
  final double? height;

  @override
  State<SleraCard> createState() => _SleraCardState();
}

class _SleraCardState extends State<SleraCard> {
  bool _isPressed = false;

  bool get _isInteractive => widget.onTap != null || widget.onLongPress != null;

  void _handleTapDown(TapDownDetails details) {
    if (!_isInteractive) return;
    HapticFeedback.lightImpact();
    setState(() => _isPressed = true);
  }

  void _handleTapUp(TapUpDetails details) {
    if (!_isInteractive) return;
    setState(() => _isPressed = false);
  }

  void _handleTapCancel() {
    if (!_isInteractive) return;
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final resolvedBg = widget.color ?? _resolveBackground(isDark);
    final resolvedBorderColor = widget.borderColor ?? _resolveBorderColor(isDark);
    final hasBorder = resolvedBorderColor != Colors.transparent;

    final borderSide = hasBorder
        ? BorderSide(
            color: resolvedBorderColor,
            width: widget.variant == SleraCardVariant.outlined ? 1.0 : 0.5,
          )
        : BorderSide.none;

    final shape = SleraShapes.card(
      radius: widget.borderRadius,
      side: borderSide,
    );

    Widget content = widget.padding != null
        ? Padding(padding: widget.padding!, child: widget.child)
        : widget.child;

    Widget cardBody = Material(
      color: resolvedBg,
      shape: shape,
      clipBehavior: widget.clipBehavior,
      child: content,
    );

    if (widget.width != null || widget.height != null) {
      cardBody = SizedBox(
        width: widget.width,
        height: widget.height,
        child: cardBody,
      );
    }

    if (_isInteractive) {
      final scale = _isPressed ? 0.985 : 1.0;

      cardBody = AnimatedScale(
        scale: scale,
        duration: AppAnimations.pressDuration,
        curve: AppAnimations.springCurve,
        child: cardBody,
      );

      cardBody = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: cardBody,
        ),
      );
    }

    if (widget.margin != null) {
      cardBody = Padding(padding: widget.margin!, child: cardBody);
    }

    return cardBody;
  }

  Color _resolveBackground(bool isDark) {
    switch (widget.variant) {
      case SleraCardVariant.elevated:
        return isDark ? AppColors.cardDark : AppColors.cardLight;
      case SleraCardVariant.filled:
        return isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt;
      case SleraCardVariant.outlined:
        return Colors.transparent;
      case SleraCardVariant.tonal:
        return isDark ? const Color(0x22FF383C) : AppColors.primarySurface;
    }
  }

  Color _resolveBorderColor(bool isDark) {
    switch (widget.variant) {
      case SleraCardVariant.elevated:
        return isDark ? AppColors.borderDark : AppColors.borderLight;
      case SleraCardVariant.filled:
        return Colors.transparent;
      case SleraCardVariant.outlined:
        return isDark ? AppColors.borderDark : AppColors.borderLight;
      case SleraCardVariant.tonal:
        return isDark ? const Color(0x33FF383C) : const Color(0x1FFF383C);
    }
  }
}

import 'dart:ui';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_shadows.dart';

/// Unified Liquid Native v3.0 frosted glass surface with top specular rim,
/// crisp hairline border, and GPU-isolated [BackdropFilter] blur across Web
/// and Native platforms.
///
/// On mobile web browsers (especially older Android Chrome), stacking multiple
/// CanvasKit [BackdropFilter] passes collapses scroll FPS. Those environments
/// automatically use a crisp translucent frost fallback (zero blur passes) so
/// every user gets smooth 60fps scrolling while preserving the glass aesthetic.
class SleraLiquidGlass extends StatelessWidget {
  const SleraLiquidGlass({
    super.key,
    required this.child,
    this.padding,
    this.width,
    this.height,
    this.constraints,
    this.borderRadius,
    this.isPill = false,
    this.blur = 16.0,
    this.color,
    this.borderColor,
    this.borderWidth = 1.0,
    this.shadows,
    this.showSpecular = true,
    this.opaque = false,
    this.heavyFrost = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final BorderRadius? borderRadius;
  final bool isPill;
  final double blur;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? shadows;
  final bool showSpecular;

  /// When true, renders a solid elevated surface with zero bleed-through.
  final bool opaque;

  /// When true, uses heavier iOS sheet/dialog frosted tinting (82–84% alpha +
  /// strong blur) so content behind stays softly visible without hurting text
  /// contrast.
  final bool heavyFrost;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobileWeb =
        kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final effectiveRadius = isPill
        ? AppRadius.pillRadius
        : (borderRadius ?? AppRadius.cardRadius);
    final effectiveShadows = shadows ??
        (isDark ? AppShadows.floatingNavDark : AppShadows.floatingNav);
    final defaultAlpha = isMobileWeb
        ? (heavyFrost ? (isDark ? 0.94 : 0.96) : (isDark ? 0.88 : 0.92))
        : (heavyFrost ? (isDark ? 0.82 : 0.84) : (isDark ? 0.64 : 0.68));
    final baseColor = color ?? ext.glassBg;
    final effectiveBg = color != null
        ? baseColor
        : baseColor.withValues(alpha: defaultAlpha);
    final effectiveBorder = borderColor ??
        (heavyFrost
            ? ext.glassBorder.withValues(alpha: isDark ? 0.24 : 0.16)
            : ext.glassBorder);
    final effectiveBlur = isMobileWeb
        ? 0.0
        : kIsWeb
        ? (heavyFrost
              ? (blur < 12.0 ? 12.0 : blur.clamp(0.0, 12.0))
              : blur.clamp(0.0, 8.0))
        : (heavyFrost
              ? (blur < 20.0 ? 20.0 : blur.clamp(0.0, 22.0))
              : blur.clamp(0.0, 18.0));

    final topSpecular = showSpecular
        ? Color.alphaBlend(
            ext.glassSpecular.withValues(
              alpha: heavyFrost
                  ? (isDark ? 0.14 : 0.30)
                  : (isDark ? 0.18 : 0.38),
            ),
            effectiveBg,
          )
        : null;

    if (opaque) {
      final solidBg = color ?? ext.cardColor;
      return RepaintBoundary(
        child: Container(
          width: width,
          height: height,
          constraints: constraints,
          padding: padding,
          decoration: BoxDecoration(
            color: solidBg.withValues(alpha: 1.0),
            borderRadius: effectiveRadius,
            border: Border.all(color: effectiveBorder, width: borderWidth),
            boxShadow: effectiveShadows,
          ),
          child: ClipRRect(
            borderRadius: effectiveRadius,
            child: child,
          ),
        ),
      );
    }

    final innerContent = Container(
      width: width,
      height: height,
      constraints: constraints,
      padding: padding,
      decoration: BoxDecoration(
        // Paint base fill once: setting both color and gradient double-blends
        // translucent glass alpha into near-opaque surfaces.
        color: showSpecular ? null : effectiveBg,
        borderRadius: effectiveRadius,
        border: Border.all(color: effectiveBorder, width: borderWidth),
        gradient: showSpecular
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.28, 1.0],
                colors: [
                  topSpecular!,
                  effectiveBg,
                  effectiveBg,
                ],
              )
            : null,
      ),
      child: child,
    );

    if (effectiveBlur <= 0.01) {
      return RepaintBoundary(
        child: CustomPaint(
          painter: _OuterGlassShadowPainter(
            borderRadius: effectiveRadius,
            shadows: effectiveShadows,
          ),
          child: ClipRRect(
            borderRadius: effectiveRadius,
            child: innerContent,
          ),
        ),
      );
    }

    return RepaintBoundary(
      child: CustomPaint(
        painter: _OuterGlassShadowPainter(
          borderRadius: effectiveRadius,
          shadows: effectiveShadows,
        ),
        child: ClipRRect(
          borderRadius: effectiveRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: effectiveBlur,
              sigmaY: effectiveBlur,
              tileMode: TileMode.clamp,
            ),
            child: innerContent,
          ),
        ),
      ),
    );
  }
}

/// Paints drop shadows exclusively outside the glass silhouette using an
/// even-odd clip so [BackdropFilter] never samples its own shadow underneath.
class _OuterGlassShadowPainter extends CustomPainter {
  const _OuterGlassShadowPainter({
    required this.borderRadius,
    required this.shadows,
  });

  final BorderRadius borderRadius;
  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    if (shadows.isEmpty || size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);

    var maxExpand = 0.0;
    for (final s in shadows) {
      final expand =
          s.blurRadius * 2.5 + s.spreadRadius.abs() + s.offset.distance;
      if (expand > maxExpand) maxExpand = expand;
    }

    final outsideClip = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(maxExpand + 4.0))
      ..addRRect(rrect);

    canvas.save();
    canvas.clipPath(outsideClip);
    for (final shadow in shadows) {
      final paint = shadow.toPaint();
      final spreadRect = rrect
          .inflate(shadow.spreadRadius)
          .shift(shadow.offset);
      canvas.drawRRect(spreadRect, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OuterGlassShadowPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.shadows != shadows;
  }
}

import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_shadows.dart';

/// Unified Liquid Native v3.0 frosted glass surface with top specular rim,
/// crisp hairline border, and GPU-isolated backdrop blur on Native.
///
/// On Web, uses a pure CanvasKit translucent specular surface inside a
/// [RepaintBoundary] instead of an `HtmlElementView` + CSS `backdrop-filter`,
/// avoiding WebGL canvas splitting and multi-frame blur stalls.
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
    this.blur = 20.0,
    this.color,
    this.borderColor,
    this.borderWidth = 1.0,
    this.shadows,
    this.showSpecular = true,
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

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveRadius = isPill
        ? AppRadius.pillRadius
        : (borderRadius ?? AppRadius.cardRadius);
    final effectiveShadows = shadows ??
        (isDark ? AppShadows.floatingNavDark : AppShadows.floatingNav);
    final effectiveBg = color ?? ext.glassBg;
    final effectiveBorder = borderColor ?? ext.glassBorder;

    final topSpecular = showSpecular
        ? Color.alphaBlend(
            ext.glassSpecular.withValues(alpha: isDark ? 0.10 : 0.22),
            effectiveBg,
          )
        : null;

    if (kIsWeb) {
      final webBg = effectiveBg.withValues(
        alpha: (effectiveBg.a * (isDark ? 1.18 : 1.12)).clamp(0.84, 0.96),
      );
      final webTop = showSpecular
          ? Color.alphaBlend(
              ext.glassSpecular.withValues(alpha: isDark ? 0.14 : 0.30),
              webBg,
            )
          : null;
      return RepaintBoundary(
        child: Container(
          width: width,
          height: height,
          constraints: constraints,
          padding: padding,
          decoration: BoxDecoration(
            color: showSpecular ? null : webBg,
            borderRadius: effectiveRadius,
            border: Border.all(color: effectiveBorder, width: borderWidth),
            boxShadow: effectiveShadows,
            gradient: showSpecular
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.28, 1.0],
                    colors: [webTop!, webBg, webBg],
                  )
                : null,
          ),
          child: child,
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

    return CustomPaint(
      painter: _OuterGlassShadowPainter(
        borderRadius: effectiveRadius,
        shadows: effectiveShadows,
      ),
      child: ClipRRect(
        borderRadius: effectiveRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: blur,
            sigmaY: blur,
            tileMode: TileMode.clamp,
          ),
          child: innerContent,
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

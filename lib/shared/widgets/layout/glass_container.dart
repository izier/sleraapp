import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_shadows.dart';

class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.padding,
    this.width,
    this.height,
    this.borderRadius,
    this.blur = 16.0,
    this.opacity = 0.78,
    this.color,
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final double blur;
  final double opacity;
  final Color? color;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveBorderRadius = borderRadius ?? AppRadius.cardRadius;
    final webFallbackAlpha = (opacity + 0.16).clamp(0.0, 0.96);
    final effectiveColor =
        color ??
        ext.surfaceElevatedColor.withValues(
          alpha: kIsWeb
              ? (isDark ? 0.92 : webFallbackAlpha)
              : (isDark ? 0.72 : opacity),
        );

    final innerSurface = Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: effectiveColor,
        borderRadius: effectiveBorderRadius,
        border: border ?? Border.all(color: ext.borderHairline, width: 0.6),
      ),
      child: child,
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: effectiveBorderRadius,
        boxShadow: isDark ? AppShadows.none : AppShadows.floatingNav,
      ),
      child: ClipRRect(
        borderRadius: effectiveBorderRadius,
        child: kIsWeb
            ? innerSurface
            : BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: innerSurface,
              ),
      ),
    );
  }
}

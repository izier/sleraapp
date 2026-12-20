import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../core/constants/app_constants.dart';

enum SleraBrandSize { sm, md, lg }

/// Geometric twin-petal S mark fallback from the Slera brand kit.
class SleraMarkGlyph extends StatelessWidget {
  const SleraMarkGlyph({
    super.key,
    this.size = 20,
    this.color = AppColors.white,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SleraPetalPainter(color: color),
    );
  }
}

class _SleraPetalPainter extends CustomPainter {
  const _SleraPetalPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final w = size.width;
    final h = size.height;

    final topPetal = Path()
      ..moveTo(w * 0.50, h * 0.08)
      ..cubicTo(w * 0.22, h * 0.08, w * 0.12, h * 0.28, w * 0.16, h * 0.50)
      ..cubicTo(w * 0.34, h * 0.54, w * 0.58, h * 0.42, w * 0.84, h * 0.18)
      ..cubicTo(w * 0.72, h * 0.10, w * 0.60, h * 0.08, w * 0.50, h * 0.08)
      ..close();

    final bottomPetal = Path()
      ..moveTo(w * 0.50, h * 0.92)
      ..cubicTo(w * 0.78, h * 0.92, w * 0.88, h * 0.72, w * 0.84, h * 0.50)
      ..cubicTo(w * 0.66, h * 0.46, w * 0.42, h * 0.58, w * 0.16, h * 0.82)
      ..cubicTo(w * 0.28, h * 0.90, w * 0.40, h * 0.92, w * 0.50, h * 0.92)
      ..close();

    canvas.drawPath(topPetal, paint);
    canvas.drawPath(bottomPetal, paint);
  }

  @override
  bool shouldRepaint(covariant _SleraPetalPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Brand lockup pairing the Vermilion `#FF383C` petal badge with the lowercase
/// `slera` wordmark in `Plus Jakarta Sans` ExtraBold.
class SleraBrandMark extends StatelessWidget {
  const SleraBrandMark({
    super.key,
    this.size = SleraBrandSize.md,
    this.showWordmark = true,
    this.wordmark = 'slera',
    this.onTap,
  });

  final SleraBrandSize size;
  final bool showWordmark;
  final String wordmark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final badgeDim = switch (size) {
      SleraBrandSize.sm => 28.0,
      SleraBrandSize.md => 34.0,
      SleraBrandSize.lg => 40.0,
    };
    final radius = switch (size) {
      SleraBrandSize.sm => 8.0,
      SleraBrandSize.md => 10.0,
      SleraBrandSize.lg => 12.0,
    };
    final glyphDim = switch (size) {
      SleraBrandSize.sm => 16.0,
      SleraBrandSize.md => 19.0,
      SleraBrandSize.lg => 22.0,
    };
    final fontSize = switch (size) {
      SleraBrandSize.sm => 20.0,
      SleraBrandSize.md => 24.0,
      SleraBrandSize.lg => 28.0,
    };
    final decodeDim = (badgeDim * 3).round();

    final lockup = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: SizedBox(
            width: badgeDim,
            height: badgeDim,
            child: Image.asset(
              AppConstants.logo,
              width: badgeDim,
              height: badgeDim,
              cacheWidth: decodeDim,
              cacheHeight: decodeDim,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: badgeDim,
                height: badgeDim,
                color: AppColors.primary,
                child: Center(
                  child: SleraMarkGlyph(size: glyphDim, color: AppColors.white),
                ),
              ),
            ),
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 10),
          Text(
            wordmark.toLowerCase(),
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: fontSize * -0.055,
              height: 1.0,
              color: ext.textPrimary,
            ),
          ),
        ],
      ],
    );

    if (onTap == null) return lockup;
    return Semantics(
      button: true,
      label: 'slera',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: lockup,
      ),
    );
  }
}

/// Pluggable clean ambient backdrop slot (Liquid Native v3.0).
/// Replaces the retired synthetic logo lattice with a calm grouped canvas and
/// an optional [patternOverlay] slot reserved for a future Batik tessellation.
class SleraBrandLatticeBackdrop extends StatelessWidget {
  const SleraBrandLatticeBackdrop({
    super.key,
    required this.child,
    this.opacity = 0.045,
    this.borderRadius,
    this.patternOverlay,
    this.showAmbientHalo = true,
  });

  final Widget child;
  final double opacity;
  final BorderRadius? borderRadius;
  final Widget? patternOverlay;
  final bool showAmbientHalo;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final haloColor = isDark
        ? AppColors.ambientGlowDark
        : AppColors.ambientGlowLight;

    final content = Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(color: ext.bgGrouped),
        ),
        if (showAmbientHalo)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -1.0),
                    radius: 1.4,
                    colors: [
                      haloColor,
                      haloColor.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.75],
                  ),
                ),
              ),
            ),
          ),
        if (patternOverlay != null)
          Positioned.fill(
            child: IgnorePointer(child: patternOverlay!),
          ),
        child,
      ],
    );

    if (borderRadius == null) return content;
    return ClipRRect(borderRadius: borderRadius!, child: content);
  }
}

/// Semantic alias pointing to [SleraBrandLatticeBackdrop].
typedef SleraBrandBackdropSlot = SleraBrandLatticeBackdrop;

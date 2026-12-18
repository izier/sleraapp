import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../core/constants/app_constants.dart';

enum SleraBrandSize { sm, md, lg }

/// Geometric twin-petal S mark from the Slera mini brand kit.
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

    // Upper-left to center petal
    final topPetal = Path()
      ..moveTo(w * 0.50, h * 0.08)
      ..cubicTo(w * 0.22, h * 0.08, w * 0.12, h * 0.28, w * 0.16, h * 0.50)
      ..cubicTo(w * 0.34, h * 0.54, w * 0.58, h * 0.42, w * 0.84, h * 0.18)
      ..cubicTo(w * 0.72, h * 0.10, w * 0.60, h * 0.08, w * 0.50, h * 0.08)
      ..close();

    // Center to lower-right petal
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

/// Subtle 4.5% opacity geometric petal lattice derived from the Slera brand kit.
class SleraBrandLatticeBackdrop extends StatelessWidget {
  const SleraBrandLatticeBackdrop({
    super.key,
    required this.child,
    this.opacity = 0.045,
    this.borderRadius,
  });

  final Widget child;
  final double opacity;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final content = Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _SleraLatticePainter(
                color: AppColors.primary.withValues(alpha: opacity),
              ),
            ),
          ),
        ),
        child,
      ],
    );

    if (borderRadius == null) return content;
    return ClipRRect(borderRadius: borderRadius!, child: content);
  }
}

class _SleraLatticePainter extends CustomPainter {
  const _SleraLatticePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    const cell = 72.0;
    for (double y = 0; y < size.height; y += cell) {
      for (double x = 0; x < size.width; x += cell) {
        final petal = Path()
          ..moveTo(x + 36, y + 12)
          ..cubicTo(x + 18, y + 12, x + 12, y + 26, x + 16, y + 38)
          ..cubicTo(x + 28, y + 40, x + 44, y + 30, x + 58, y + 18)
          ..close();
        final mirror = Path()
          ..moveTo(x + 36, y + 60)
          ..cubicTo(x + 54, y + 60, x + 60, y + 46, x + 56, y + 34)
          ..cubicTo(x + 44, y + 32, x + 28, y + 42, x + 14, y + 54)
          ..close();
        canvas.drawPath(petal, paint);
        canvas.drawPath(mirror, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SleraLatticePainter oldDelegate) =>
      oldDelegate.color != color;
}

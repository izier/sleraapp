import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

/// Browser-composited CSS `backdrop-filter` glass surface for Flutter Web.
///
/// External photos without CORS headers fall back to DOM `<img>` platform
/// views, which split CanvasKit into layers above and below the `<img>`. A
/// Flutter [BackdropFilter] in the overlay canvas cannot read pixels from
/// either the `<img>` or the canvas beneath it. Rendering the frosted surface
/// as a DOM `<div>` with CSS `backdrop-filter` lets the browser blur every
/// layer behind it (CanvasKit text/UI and DOM `<img>` elements alike).
///
/// Keep this widget free of ancestor `ClipRRect`/`ClipPath`/`Opacity` widgets
/// because Chromium treats them as backdrop roots that disable blurring.
class WebLiquidGlassBackdrop extends StatefulWidget {
  const WebLiquidGlassBackdrop({
    super.key,
    required this.borderRadius,
    required this.isPill,
    required this.blur,
    required this.backgroundColor,
    this.topSpecularColor,
    required this.borderColor,
    required this.borderWidth,
  });

  final BorderRadius borderRadius;
  final bool isPill;
  final double blur;
  final Color backgroundColor;
  final Color? topSpecularColor;
  final Color borderColor;
  final double borderWidth;

  @override
  State<WebLiquidGlassBackdrop> createState() => _WebLiquidGlassBackdropState();
}

class _WebLiquidGlassBackdropState extends State<WebLiquidGlassBackdrop> {
  web.HTMLDivElement? _div;

  void _handleElementCreated(Object element) {
    _div = element as web.HTMLDivElement;
    _applyStyles();
  }

  @override
  void didUpdateWidget(covariant WebLiquidGlassBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.blur != widget.blur ||
        oldWidget.borderRadius != widget.borderRadius ||
        oldWidget.isPill != widget.isPill ||
        oldWidget.backgroundColor != widget.backgroundColor ||
        oldWidget.topSpecularColor != widget.topSpecularColor ||
        oldWidget.borderColor != widget.borderColor ||
        oldWidget.borderWidth != widget.borderWidth) {
      _applyStyles();
    }
  }

  @override
  void dispose() {
    _div = null;
    super.dispose();
  }

  String _cssRgba(Color color) {
    final r = (color.r * 255.0).round().clamp(0, 255);
    final g = (color.g * 255.0).round().clamp(0, 255);
    final b = (color.b * 255.0).round().clamp(0, 255);
    final a = color.a.clamp(0.0, 1.0).toStringAsFixed(3);
    return 'rgba($r, $g, $b, $a)';
  }

  void _applyStyles() {
    final div = _div;
    if (div == null) return;
    final style = div.style;
    style.width = '100%';
    style.height = '100%';
    style.boxSizing = 'border-box';
    style.pointerEvents = 'none';
    style.userSelect = 'none';
    style.display = 'block';

    if (widget.isPill) {
      style.borderRadius = '9999px';
    } else {
      final tl = widget.borderRadius.topLeft.x;
      final tr = widget.borderRadius.topRight.x;
      final br = widget.borderRadius.bottomRight.x;
      final bl = widget.borderRadius.bottomLeft.x;
      style.borderRadius = '${tl}px ${tr}px ${br}px ${bl}px';
    }

    final bgRgba = _cssRgba(widget.backgroundColor);
    if (widget.topSpecularColor != null) {
      final specRgba = _cssRgba(widget.topSpecularColor!);
      style.background =
          'linear-gradient(180deg, $specRgba 0%, $bgRgba 28%, $bgRgba 100%)';
    } else {
      style.background = bgRgba;
    }

    style.border = widget.borderWidth > 0
        ? '${widget.borderWidth.toStringAsFixed(2)}px solid ${_cssRgba(widget.borderColor)}'
        : 'none';

    final filterValue = 'blur(${widget.blur.toStringAsFixed(1)}px) saturate(180%)';
    style.setProperty('backdrop-filter', filterValue);
    style.setProperty('-webkit-backdrop-filter', filterValue);
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: HtmlElementView.fromTagName(
        tagName: 'div',
        onElementCreated: _handleElementCreated,
      ),
    );
  }
}

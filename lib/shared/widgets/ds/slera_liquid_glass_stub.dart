import 'package:material_ui/material_ui.dart';

/// Non-web stub; native platforms use Flutter's [BackdropFilter] directly.
class WebLiquidGlassBackdrop extends StatelessWidget {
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
  Widget build(BuildContext context) => const SizedBox.shrink();
}

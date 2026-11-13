import 'package:material_ui/material_ui.dart';

class WebRecipeImage extends StatelessWidget {
  const WebRecipeImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    required this.fit,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

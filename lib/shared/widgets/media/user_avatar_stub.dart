import 'package:material_ui/material_ui.dart';

class WebAvatarView extends StatelessWidget {
  const WebAvatarView({super.key, required this.url, required this.radius});

  final String url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

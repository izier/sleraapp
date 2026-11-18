import 'dart:ui_web' as ui_web;
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

class WebRecipeImage extends StatefulWidget {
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
  State<WebRecipeImage> createState() => _WebRecipeImageState();
}

class _WebRecipeImageState extends State<WebRecipeImage> {
  late String _viewId;

  @override
  void initState() {
    super.initState();
    _registerView();
  }

  @override
  void didUpdateWidget(covariant WebRecipeImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.fit != widget.fit) {
      _registerView();
    }
  }

  void _registerView() {
    _viewId = 'img-${identityHashCode(this)}-${widget.url.hashCode}';
    ui_web.platformViewRegistry.registerViewFactory(_viewId, (int id) {
      final img = web.HTMLImageElement()
        ..src = widget.url
        ..loading = 'lazy'
        ..decoding = 'async'
        ..style.pointerEvents = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = widget.fit == BoxFit.cover ? 'cover' : 'contain';
      return img;
    });
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: HtmlElementView(viewType: _viewId),
      ),
    );
  }
}

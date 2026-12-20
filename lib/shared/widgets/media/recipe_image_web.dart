import 'dart:js_interop';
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
  static final Set<String> _registeredViewIds = <String>{};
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
    final fitMode = widget.fit == BoxFit.cover ? 'cover' : 'contain';
    _viewId = 'img-${widget.url.hashCode}-$fitMode';
    if (_registeredViewIds.add(_viewId)) {
      final url = widget.url;
      ui_web.platformViewRegistry.registerViewFactory(_viewId, (int id) {
        final img = web.HTMLImageElement()
          ..src = url
          ..loading = 'eager'
          ..decoding = 'async'
          ..style.display = 'block'
          ..style.pointerEvents = 'none'
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.objectFit = fitMode
          ..onerror = (web.Event e) {
            final target = e.target;
            if (target != null) {
              (target as web.HTMLImageElement).style.display = 'none';
            }
          }.toJS;
        return img;
      });
    }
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

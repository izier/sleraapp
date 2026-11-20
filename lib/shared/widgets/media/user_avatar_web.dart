import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

class WebAvatarView extends StatefulWidget {
  const WebAvatarView({super.key, required this.url, required this.radius});

  final String url;
  final double radius;

  @override
  State<WebAvatarView> createState() => _WebAvatarViewState();
}

class _WebAvatarViewState extends State<WebAvatarView> {
  late String _viewId;

  @override
  void initState() {
    super.initState();
    _registerView();
  }

  @override
  void didUpdateWidget(covariant WebAvatarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _registerView();
    }
  }

  void _registerView() {
    _viewId = 'avatar-${identityHashCode(this)}-${widget.url.hashCode}';
    ui_web.platformViewRegistry.registerViewFactory(_viewId, (int id) {
      final img = web.HTMLImageElement()
        ..src = widget.url
        ..style.pointerEvents = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'cover'
        ..style.borderRadius = '50%'
        ..onerror = (web.Event e) {
          (e.target as web.HTMLImageElement).style.display = 'none';
        }.toJS;
      return img;
    });
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: widget.radius * 2,
        height: widget.radius * 2,
        child: HtmlElementView(viewType: _viewId),
      ),
    );
  }
}

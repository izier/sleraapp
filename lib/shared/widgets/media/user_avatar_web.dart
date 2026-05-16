import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

class WebAvatarView extends StatelessWidget {
  const WebAvatarView({
    super.key,
    required this.url,
    required this.radius,
  });

  final String url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    // Native <img> fallback for Chrome decoding/CORS issues
    final viewId = 'avatar-${url.hashCode}';
    ui_web.platformViewRegistry.registerViewFactory(viewId, (int id) {
      final img = web.HTMLImageElement()
        ..src = url
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'cover'
        ..style.borderRadius = '50%'
        ..onerror = (web.Event e) {
          // Fallback to placeholder color/icon if image fails
          (e.target as web.HTMLImageElement).style.display = 'none';
        }.toJS;
      return img;
    });

    return SizedBox(
      width: radius * 2,
      height: radius * 2,
      child: HtmlElementView(viewType: viewId),
    );
  }
}

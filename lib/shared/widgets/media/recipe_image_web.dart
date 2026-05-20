import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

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
    final viewId = 'img-${url.hashCode}';
    ui_web.platformViewRegistry.registerViewFactory(viewId, (int id) {
      final img = web.HTMLImageElement()
        ..src = url
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = fit == BoxFit.cover ? 'cover' : 'contain';
      return img;
    });

    return SizedBox(
      width: width,
      height: height,
      child: HtmlElementView(viewType: viewId),
    );
  }
}

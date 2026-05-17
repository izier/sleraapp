import 'dart:io';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:web/web.dart' as web;

import '../../../app/theme/tokens/app_radius.dart';
import '../loading/loading_widgets.dart';
import 'image_gallery_viewer.dart';

class RecipeImage extends StatelessWidget {
  const RecipeImage({
    super.key,
    this.url,
    this.width,
    this.height,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.enableFullscreen = false,
    this.galleryUrls,
  });

  final String? url;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxFit fit;
  final bool enableFullscreen;
  final List<String>? galleryUrls;

  bool get _isLocal => url != null && !url!.startsWith('http') && !url!.startsWith('blob:');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = borderRadius ?? AppRadius.cardRadius;
    final hasUrl = url != null && url!.trim().isNotEmpty;

    Widget placeholder = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: radius,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            CupertinoIcons.flame_fill,
            color: theme.colorScheme.primary.withValues(alpha: 0.2),
            size: (width ?? 40) * 0.4,
          ),
          if (hasUrl)
            const AppleLoadingIndicator(size: 20),
        ],
      ),
    );

    if (!hasUrl) {
      return placeholder;
    }

    Widget content;
    if (!kIsWeb && _isLocal) {
      content = Image.file(
        File(url!),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          if (kDebugMode) print('[RecipeImage] File Error: $error');
          return placeholder;
        },
      );
    } else if (kIsWeb && url!.startsWith('http')) {
      // Professional fix for EncodingError/CORS on Chrome: Use native <img> tag
      final viewId = 'img-${url.hashCode}';
      ui_web.platformViewRegistry.registerViewFactory(viewId, (int id) {
        final img = web.HTMLImageElement()
          ..src = url!
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.objectFit = fit == BoxFit.cover ? 'cover' : 'contain';
        return img;
      });

      content = SizedBox(
        width: width,
        height: height,
        child: HtmlElementView(viewType: viewId),
      );
    } else {
      content = CachedNetworkImage(
        imageUrl: url!,
        width: width,
        height: height,
        fit: fit,
        placeholder: (context, url) => placeholder,
        errorWidget: (context, url, error) {
          if (kDebugMode) {
            print('[RecipeImage] Loading Error for URL: $url');
          }
          return placeholder;
        },
      );
    }

    Widget wrapped = ClipRRect(
      borderRadius: radius,
      child: content,
    );

    if (enableFullscreen) {
      return GestureDetector(
        onTap: () => _openFullscreen(context),
        child: wrapped,
      );
    }

    return wrapped;
  }

  void _openFullscreen(BuildContext context) {
    if (url == null) return;
    
    final urls = galleryUrls ?? [url!];
    final index = urls.indexOf(url!);
    
    ImageGalleryViewer.show(
      context, 
      urls, 
      initialIndex: index != -1 ? index : 0,
    );
  }
}

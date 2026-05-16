import 'dart:io';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:web/web.dart' as web;

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.url,
    this.radius = 20,
    this.borderWidth = 0,
    this.borderColor,
  });

  final String? url;
  final double radius;
  final double borderWidth;
  final Color? borderColor;

  bool get _isLocal => url != null && !url!.startsWith('http') && !url!.startsWith('blob:');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    Widget placeholder = CircleAvatar(
      radius: radius,
      backgroundColor: theme.colorScheme.primaryContainer,
      child: Icon(
        CupertinoIcons.person_fill,
        size: radius * 1.1,
        color: theme.colorScheme.primary,
      ),
    );

    Widget content;
    if (url != null && url!.trim().isNotEmpty && url != 'null') {
      Widget image;
      if (!kIsWeb && _isLocal) {
        image = Image.file(
          File(url!),
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            if (kDebugMode) print('[UserAvatar] File Error: $error');
            return placeholder;
          },
        );
      } else if (kIsWeb && url!.startsWith('http')) {
        // Native <img> fallback for Chrome decoding/CORS issues
        final viewId = 'avatar-${url.hashCode}';
        ui_web.platformViewRegistry.registerViewFactory(viewId, (int id) {
          final img = web.HTMLImageElement()
            ..src = url!
            ..style.width = '100%'
            ..style.height = '100%'
            ..style.objectFit = 'cover'
            ..style.borderRadius = '50%';
          return img;
        });

        image = SizedBox(
          width: radius * 2,
          height: radius * 2,
          child: HtmlElementView(viewType: viewId),
        );
      } else {
        image = CachedNetworkImage(
          imageUrl: url!,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          placeholder: (context, url) => placeholder,
          errorWidget: (context, url, error) {
            if (kDebugMode) {
              print('[UserAvatar] Loading Error for URL: $url');
            }
            return placeholder;
          },
        );
      }
      content = ClipOval(child: image);
    } else {
      content = placeholder;
    }

    if (borderWidth > 0) {
      return Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: borderColor ?? theme.colorScheme.surface,
            width: borderWidth,
          ),
        ),
        child: content,
      );
    }

    return content;
  }
}

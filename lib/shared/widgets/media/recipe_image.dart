import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:slera/shared/widgets/media/recipe_image_stub.dart'
    if (dart.library.js_interop) 'package:slera/shared/widgets/media/recipe_image_web.dart'
    as web_image;

import '../../../app/theme/tokens/app_icons.dart';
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

  bool _isLocalUrl(String value) =>
      !value.startsWith('http') && !value.startsWith('blob:');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = borderRadius ?? AppRadius.cardRadius;
    final cleanUrl = url?.trim();
    final hasUrl = cleanUrl != null && cleanUrl.isNotEmpty;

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
          AppIcon(
            AppIcons.cook,
            selected: true,
            color: theme.colorScheme.primary.withValues(alpha: 0.2),
            size:
                ((width != null && width!.isFinite)
                    ? width!
                    : AppIconSize.hero) *
                0.4,
          ),
          if (hasUrl) const AppleLoadingIndicator(size: AppIconSize.control),
        ],
      ),
    );

    if (!hasUrl) {
      return placeholder;
    }

    final imageUrl = cleanUrl;
    Widget content;
    if (!kIsWeb && _isLocalUrl(imageUrl)) {
      content = Image.file(
        File(imageUrl),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          if (kDebugMode) print('[RecipeImage] File Error: $error');
          return placeholder;
        },
      );
    } else if (kIsWeb && imageUrl.startsWith('http')) {
      content = web_image.WebRecipeImage(
        url: imageUrl,
        width: width,
        height: height,
        fit: fit,
      );
    } else {
      final memWidth = (width != null && width!.isFinite)
          ? (width! * 2.5).round().clamp(100, 1080)
          : 600;
      final memHeight = (height != null && height!.isFinite)
          ? (height! * 2.5).round().clamp(100, 1080)
          : null;

      content = CachedNetworkImage(
        imageUrl: imageUrl,
        width: width,
        height: height,
        fit: fit,
        memCacheWidth: memWidth,
        memCacheHeight: memHeight,
        placeholder: (context, url) => placeholder,
        errorWidget: (context, url, error) {
          if (kDebugMode) {
            print('[RecipeImage] Loading Error for URL: $url');
          }
          return placeholder;
        },
      );
    }

    Widget wrapped = ClipRRect(borderRadius: radius, child: content);

    if (enableFullscreen) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openFullscreen(context),
        child: wrapped,
      );
    }

    return wrapped;
  }

  void _openFullscreen(BuildContext context) {
    final cleanUrl = url?.trim();
    if (cleanUrl == null || cleanUrl.isEmpty) return;

    final urls = galleryUrls ?? [cleanUrl];
    final index = urls.indexOf(cleanUrl);

    ImageGalleryViewer.show(
      context,
      urls,
      initialIndex: index != -1 ? index : 0,
    );
  }
}

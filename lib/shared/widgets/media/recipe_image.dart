import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:slera/shared/widgets/media/recipe_image_stub.dart'
    if (dart.library.js_interop) 'package:slera/shared/widgets/media/recipe_image_web.dart'
    as web_image;

import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../l10n/app_localizations.dart';
import '../feedback/slera_toast.dart';
import '../loading/loading_widgets.dart';
import 'image_gallery_viewer.dart';
import 'web_image_actions.dart';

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
    this.memCacheWidthOverride,
    this.usePlatformViewOnWeb = true,
  });

  final String? url;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxFit fit;
  final bool enableFullscreen;
  final List<String>? galleryUrls;
  final int? memCacheWidthOverride;
  final bool usePlatformViewOnWeb;

  bool _isLocalUrl(String value) =>
      !value.startsWith('http') && !value.startsWith('blob:');

  Widget _buildPlaceholder(
    ThemeData theme,
    BorderRadius radius, {
    required bool showSpinner,
  }) {
    return Container(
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
          if (showSpinner) const AppleLoadingIndicator.medium(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = borderRadius ?? AppRadius.cardRadius;
    final cleanUrl = url?.trim();
    final hasUrl = cleanUrl != null && cleanUrl.isNotEmpty;

    if (!hasUrl) {
      return _buildPlaceholder(theme, radius, showSpinner: false);
    }

    final imageUrl = cleanUrl;
    Widget content;
    if (!kIsWeb && _isLocalUrl(imageUrl)) {
      final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
      final int? fileCacheWidth;
      final int? fileCacheHeight;
      if (memCacheWidthOverride != null) {
        fileCacheWidth = memCacheWidthOverride;
        fileCacheHeight = null;
      } else if (width != null && width!.isFinite) {
        fileCacheWidth = (width! * dpr).round().clamp(100, 1080);
        fileCacheHeight = null;
      } else if (height != null && height!.isFinite) {
        fileCacheWidth = null;
        fileCacheHeight = (height! * dpr).round().clamp(100, 1080);
      } else {
        fileCacheWidth = 600;
        fileCacheHeight = null;
      }
      content = Image.file(
        File(imageUrl),
        width: width,
        height: height,
        fit: fit,
        cacheWidth: fileCacheWidth,
        cacheHeight: fileCacheHeight,
        errorBuilder: (context, error, stackTrace) {
          if (kDebugMode) print('[RecipeImage] File Error: $error');
          return _buildPlaceholder(theme, radius, showSpinner: false);
        },
      );
    } else if (kIsWeb && imageUrl.startsWith('http')) {
      final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
      final webCacheWidth =
          memCacheWidthOverride ??
          ((width != null && width!.isFinite)
              ? (width! * dpr).round().clamp(100, 1080)
              : null);
      final webCacheHeight = memCacheWidthOverride != null
          ? null
          : ((webCacheWidth == null && height != null && height!.isFinite)
                ? (height! * dpr).round().clamp(100, 1080)
                : null);

      final isKnownNonCorsHost = imageUrl.contains('cpcdn.com');
      if (isKnownNonCorsHost && usePlatformViewOnWeb) {
        content = web_image.WebRecipeImage(
          url: imageUrl,
          width: width,
          height: height,
          fit: fit,
        );
      } else {
        // Render on Flutter CanvasKit first so BackdropFilter blurs images
        // natively and avoid HtmlElementView clipping in scroll views; fall
        // back to native <img> only if CORS blocks canvas decoding.
        content = Image.network(
          imageUrl,
          width: width,
          height: height,
          fit: fit,
          gaplessPlayback: true,
          cacheWidth: webCacheWidth,
          cacheHeight: webCacheHeight,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _buildPlaceholder(theme, radius, showSpinner: true);
          },
          errorBuilder: (context, error, stackTrace) {
            if (usePlatformViewOnWeb) {
              return web_image.WebRecipeImage(
                url: imageUrl,
                width: width,
                height: height,
                fit: fit,
              );
            }
            if (kDebugMode) {
              print('[RecipeImage] Web CanvasKit Error for URL: $imageUrl ($error)');
            }
            return _buildPlaceholder(theme, radius, showSpinner: false);
          },
        );
      }
    } else if (kIsWeb &&
        (imageUrl.startsWith('blob:') || imageUrl.startsWith('data:'))) {
      content = Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          if (kDebugMode) {
            print('[RecipeImage] Web local URL Error: $error');
          }
          return _buildPlaceholder(theme, radius, showSpinner: false);
        },
      );
    } else {
      final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
      final memWidth =
          memCacheWidthOverride ??
          ((width != null && width!.isFinite)
              ? (width! * dpr).round().clamp(100, 1080)
              : 600);
      final memHeight = memCacheWidthOverride != null
          ? null
          : ((height != null && height!.isFinite)
                ? (height! * dpr).round().clamp(100, 1080)
                : null);

      content = CachedNetworkImage(
        imageUrl: imageUrl,
        width: width,
        height: height,
        fit: fit,
        memCacheWidth: memWidth,
        memCacheHeight: memHeight,
        placeholder: (context, url) =>
            _buildPlaceholder(theme, radius, showSpinner: true),
        errorWidget: (context, url, error) {
          if (kDebugMode) {
            print('[RecipeImage] Loading Error for URL: $url');
          }
          return _buildPlaceholder(theme, radius, showSpinner: false);
        },
      );
    }

    final wrapped = radius == BorderRadius.zero
        ? content
        : ClipRRect(borderRadius: radius, child: content);

    if (enableFullscreen) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openFullscreen(context),
        onSecondaryTapUp: kIsWeb && imageUrl.startsWith('http')
            ? (details) => _showWebImageMenu(context, details.globalPosition, imageUrl)
            : null,
        child: wrapped,
      );
    }

    if (kIsWeb && imageUrl.startsWith('http')) {
      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onSecondaryTapUp: (details) =>
            _showWebImageMenu(context, details.globalPosition, imageUrl),
        child: wrapped,
      );
    }

    return wrapped;
  }

  Future<void> _showWebImageMenu(
    BuildContext context,
    Offset globalPosition,
    String imageUrl,
  ) async {
    final t = AppLocalizations.of(context)!;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    final size = overlay?.size ?? const Size(1440, 900);
    final choice = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        size.width - globalPosition.dx,
        size.height - globalPosition.dy,
      ),
      items: [
        PopupMenuItem(value: 'copy_image', child: Text(t.imageContextCopyImage)),
        PopupMenuItem(value: 'copy_link', child: Text(t.imageContextCopyLink)),
        PopupMenuItem(value: 'open_tab', child: Text(t.imageContextOpenTab)),
      ],
    );
    if (!context.mounted || choice == null) return;
    if (choice == 'copy_image') {
      final copied = await copyWebImageToClipboard(imageUrl);
      if (!context.mounted) return;
      if (copied) {
        SleraToast.success(context, t.imageCopiedSuccess);
      } else {
        await Clipboard.setData(ClipboardData(text: imageUrl));
        if (context.mounted) {
          SleraToast.success(context, t.imageLinkCopiedSuccess);
        }
      }
    } else if (choice == 'copy_link') {
      await Clipboard.setData(ClipboardData(text: imageUrl));
      if (context.mounted) {
        SleraToast.success(context, t.imageLinkCopiedSuccess);
      }
    } else if (choice == 'open_tab') {
      openWebImageInNewTab(imageUrl);
    }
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

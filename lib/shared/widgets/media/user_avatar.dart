import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';

// Item 13: Using conditional imports for web-specific components
import 'package:slera/shared/widgets/media/user_avatar_stub.dart'
    if (dart.library.js_interop) 'package:slera/shared/widgets/media/user_avatar_web.dart'
    as web_avatar;

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.url,
    this.radius = 20,
    this.borderWidth = 0,
    this.borderColor,
    this.onTap,
    this.isGroup = false,
  });

  final String? url;
  final double radius;
  final double borderWidth;
  final Color? borderColor;
  final VoidCallback? onTap;
  final bool isGroup;

  static bool hasImage(String? url) {
    final cleanUrl = url?.trim();
    return cleanUrl != null &&
        cleanUrl.isNotEmpty &&
        cleanUrl != 'null' &&
        cleanUrl != 'undefined' &&
        !cleanUrl.contains('placeholder') &&
        !cleanUrl.startsWith('assets/');
  }

  bool get _isLocal =>
      url != null && !url!.startsWith('http') && !url!.startsWith('blob:');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget placeholder = CircleAvatar(
      radius: radius,
      backgroundColor: theme.colorScheme.surfaceContainerHighest,
      child: AppIcon(
        isGroup ? AppIcons.people : AppIcons.profile,
        selected: true,
        size: radius * 1.1,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );

    Widget content;
    if (hasImage(url)) {
      final avatarMemSize = (radius.isFinite ? (radius * 4).round() : 120)
          .clamp(60, 400);
      Widget image;
      if (!kIsWeb && _isLocal) {
        image = Image.file(
          File(url!),
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          cacheWidth: avatarMemSize,
          errorBuilder: (context, error, stackTrace) {
            if (kDebugMode) print('[UserAvatar] File Error: $error');
            return placeholder;
          },
        );
      } else if (kIsWeb && url!.startsWith('http')) {
        // Render on Flutter canvas first to avoid HtmlElementView clipping inside modal sheets;
        // fall back to native <img> if XHR/CORS blocks canvas decoding.
        image = Image.network(
          url!,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          cacheWidth: avatarMemSize,
          errorBuilder: (context, error, stackTrace) {
            return web_avatar.WebAvatarView(url: url!, radius: radius);
          },
        );
      } else {
        image = CachedNetworkImage(
          imageUrl: url!,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          memCacheWidth: avatarMemSize,
          memCacheHeight: avatarMemSize,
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

    if (onTap != null) {
      content = GestureDetector(onTap: onTap, child: content);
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

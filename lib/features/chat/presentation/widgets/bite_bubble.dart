import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../domain/entities/chat_message.dart';

class BiteBubble extends StatelessWidget {
  const BiteBubble({
    super.key,
    required this.message,
    required this.isCurrentUser,
  });

  final ChatMessage message;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;

    final title = message.videoPostTitle ?? t.chatBiteVideo;
    final thumbnailUrl = message.videoPostThumbnailUrl;
    final authorName = message.videoPostAuthorName;
    final authorAvatarUrl = message.videoPostAuthorAvatarUrl;
    final durationSeconds = message.videoPostDurationSeconds;

    return GestureDetector(
      onTap: () {
        context.push(RouteNames.videoFeed);
      },
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: AppRadius.cardRadius,
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.3),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Video Thumbnail with Play Button Overlay
            Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  child: thumbnailUrl != null && thumbnailUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: thumbnailUrl,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            height: 150,
                            color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
                            child: const Center(child: AppleLoadingIndicator(size: 20)),
                          ),
                          errorWidget: (context, url, error) => Container(
                            height: 150,
                            color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
                            child: Center(
                              child: Icon(CupertinoIcons.play_rectangle, size: 40, color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ),
                        )
                      : Container(
                          height: 150,
                          color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
                          child: Center(
                            child: Icon(CupertinoIcons.play_rectangle, size: 40, color: theme.colorScheme.onSurfaceVariant),
                          ),
                        ),
                ),
                // Play Icon Button overlay
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppColors.overlayMid,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.play_fill,
                    color: AppColors.textOnDark,
                    size: 24,
                  ),
                ),
                if (durationSeconds != null && durationSeconds > 0)
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.overlayDark,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${durationSeconds ~/ 60}:${(durationSeconds % 60).toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (authorName != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        UserAvatar(
                          radius: 10,
                          url: authorAvatarUrl,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '@$authorName',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../providers/video_post_provider.dart';

class BiteCard extends StatelessWidget {
  const BiteCard({
    super.key,
    required this.bite,
    this.onTap,
    this.showModerationStatus = true,
  });

  final VideoPost bite;
  final VoidCallback? onTap;
  final bool showModerationStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPending = bite.status == 'pending_review';
    final isFlagged = bite.status.startsWith('flagged');

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: AppRadius.cardRadius,
        child: Material(
          color: theme.colorScheme.surfaceContainerHighest,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.cardRadius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Thumbnail
                if (bite.thumbnail.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: bite.thumbnail,
                    fit: BoxFit.cover,
                    memCacheWidth: 600,
                    memCacheHeight: 900,
                    placeholder: (_, _) => _fallbackPlaceholder(theme),
                    errorWidget: (_, _, _) => _fallbackPlaceholder(theme),
                  )
                else
                  _fallbackPlaceholder(theme),

              // Dark gradient overlay
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.2),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.85),
                      ],
                      stops: const [0.0, 0.4, 1.0],
                    ),
                  ),
                ),
              ),

              // Play icon badge (Top Right)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.play_fill,
                    color: Colors.white,
                    size: 12,
                  ),
                ),
              ),

              // Status badge if pending/flagged (Top Left)
              if (showModerationStatus && (isPending || isFlagged))
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isPending
                          ? AppColors.warning.withValues(alpha: 0.9)
                          : AppColors.error.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isPending ? 'Under Review' : 'Flagged',
                      style: AppTypography.caption2Emphasized.copyWith(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

              // Bottom details (Title, Creator, Recipe tag)
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      bite.title.isNotEmpty ? bite.title : bite.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '@${bite.creatorName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 10,
                            ),
                          ),
                        ),
                        if (bite.likesCount > 0) ...[
                          const Icon(
                            CupertinoIcons.heart_fill,
                            size: 10,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${bite.likesCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (bite.recipeId != null && bite.recipeId!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              CupertinoIcons.book,
                              size: 9,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                bite.recipeTitle ?? 'Recipe Attached',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _fallbackPlaceholder(ThemeData theme) {
    return Container(
      color: theme.colorScheme.surfaceContainerHighest,
      child: const Center(
        child: Icon(
          CupertinoIcons.play_rectangle,
          size: 32,
          color: Colors.grey,
        ),
      ),
    );
  }
}

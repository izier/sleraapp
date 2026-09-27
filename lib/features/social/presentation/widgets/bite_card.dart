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
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.overlayLight,
                        AppColors.transparent,
                        AppColors.overlayDark,
                      ],
                      stops: [0.0, 0.4, 1.0],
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
                  decoration: const BoxDecoration(
                    color: AppColors.overlayMid,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.play_fill,
                    color: AppColors.textOnDark,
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
                        color: AppColors.textOnPrimary,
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
                        color: AppColors.textOnDark,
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
                              color: AppColors.textOnDark.withValues(alpha: 0.8),
                              fontSize: 10,
                            ),
                          ),
                        ),
                        if (bite.likesCount > 0) ...[
                          const Icon(
                            CupertinoIcons.heart_fill,
                            size: 10,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${bite.likesCount}',
                            style: const TextStyle(
                              color: AppColors.textOnDark,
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
                              color: AppColors.textOnPrimary,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                bite.recipeTitle ?? 'Recipe Attached',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textOnPrimary,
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
      child: Center(
        child: Icon(
          CupertinoIcons.play_rectangle,
          size: 32,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

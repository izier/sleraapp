import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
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
                top: AppSpacing.sm,
                right: AppSpacing.sm,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.xs6),
                  decoration: const BoxDecoration(
                    color: AppColors.overlayMid,
                    shape: BoxShape.circle,
                  ),
                  child: const AppIcon(
                    AppIcons.play,
                    selected: true,
                    color: AppColors.textOnDark,
                    size: 12,
                  ),
                ),
              ),

              // Status badge if pending/flagged (Top Left)
              if (showModerationStatus && (isPending || isFlagged))
                Positioned(
                  top: AppSpacing.sm,
                  left: AppSpacing.sm,
                  child: SleraBadge(
                    label: isPending ? 'Under Review' : 'Flagged',
                    tone: isPending
                        ? SleraBadgeTone.warning
                        : SleraBadgeTone.error,
                    solid: true,
                    compact: true,
                  ),
                ),

              // Bottom details (Title, Creator, Recipe tag)
              Positioned(
                bottom: AppSpacing.sm,
                left: AppSpacing.sm,
                right: AppSpacing.sm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      bite.title.isNotEmpty ? bite.title : bite.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: AppColors.textOnDark,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '@${bite.creatorName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption2.copyWith(
                              color: AppColors.textSecondaryDark,
                            ),
                          ),
                        ),
                        if (bite.likesCount > 0) ...[
                          const AppIcon(
                            AppIcons.heart,
                            selected: true,
                            size: 10,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          Text(
                            '${bite.likesCount}',
                            style: AppTypography.caption2.copyWith(
                              color: AppColors.textOnDark,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (bite.recipeId != null && bite.recipeId!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      SleraBadge(
                        label: bite.recipeTitle ?? 'Recipe Attached',
                        tone: SleraBadgeTone.primary,
                        icon: AppIcons.recipes,
                        solid: true,
                        compact: true,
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
        child: AppIcon(
          AppIcons.video,
          size: AppIconSize.hero,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

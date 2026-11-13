import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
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
    final textPrimary = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;

    return GestureDetector(
      onTap: () {
        context.push(
          RouteNames.videoFeed,
          extra: {
            if (message.videoPostId != null &&
                message.videoPostId!.isNotEmpty)
              'biteId': message.videoPostId!,
          },
        );
      },
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceLight,
          borderRadius: AppRadius.cardRadius,
          border: Border.all(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
          ),
          boxShadow: AppShadows.card,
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
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.card),
                  ),
                  child: thumbnailUrl != null && thumbnailUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: thumbnailUrl,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            height: 150,
                            color: isDark
                                ? AppColors.surfaceDark
                                : AppColors.surfaceAlt,
                            child: const Center(
                              child: AppleLoadingIndicator(size: 20),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            height: 150,
                            color: isDark
                                ? AppColors.surfaceDark
                                : AppColors.surfaceAlt,
                            child: Center(
                              child: AppIcon.svg(
                                SleraIcons.play_rectangle,
                                size: AppIconSize.hero,
                                color: textSecondary,
                              ),
                            ),
                          ),
                        )
                      : Container(
                          height: 150,
                          color: isDark
                              ? AppColors.surfaceDark
                              : AppColors.surfaceAlt,
                          child: Center(
                            child: AppIcon.svg(
                              SleraIcons.play_rectangle,
                              size: AppIconSize.hero,
                              color: textSecondary,
                            ),
                          ),
                        ),
                ),
                // Play Icon Button overlay
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: const BoxDecoration(
                    color: AppColors.overlayMid,
                    shape: BoxShape.circle,
                  ),
                  child: const AppIcon.svg(
                    SleraIcons.playFill,
                    color: AppColors.textOnDark,
                    size: AppIconSize.feature,
                  ),
                ),
                if (durationSeconds != null && durationSeconds > 0)
                  Positioned(
                    bottom: AppSpacing.xs,
                    right: AppSpacing.xs,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.xs / 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.overlayDark,
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                      child: Text(
                        '${durationSeconds ~/ 60}:${(durationSeconds % 60).toString().padLeft(2, '0')}',
                        style: AppTypography.caption2.copyWith(
                          color: AppColors.textOnDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.subheadline.copyWith(
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (authorName != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        UserAvatar(radius: 10, url: authorAvatarUrl),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            '@$authorName',
                            style: AppTypography.caption1.copyWith(
                              color: textSecondary,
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

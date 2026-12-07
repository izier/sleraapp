import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Computes a consistent social counter even before backend triggers update the
/// parent document's cached counter (e.g. reposts showing `0` while active).
int resolveDisplayedSocialCount({
  required int serverCount,
  required int delta,
  required bool isActive,
}) {
  final effectiveBase = (isActive && serverCount == 0 && delta == 0)
      ? 1
      : serverCount;
  return math.max(isActive ? 1 : 0, effectiveBase + delta);
}

/// Unified bottom social bar shared between expanded Recipe cards and Post cards
/// so Like, Comment, Repost, and Save share identical sizing, alignment, and spacing.
class SocialActionBar extends StatelessWidget {
  const SocialActionBar({
    super.key,
    required this.isLiked,
    required this.likesCount,
    required this.onLikeTap,
    required this.commentsCount,
    required this.onCommentTap,
    this.isReposted = false,
    this.repostsCount = 0,
    this.onRepostTap,
    required this.isSaved,
    required this.onSaveTap,
    this.padding,
    this.compact = false,
  });

  final bool isLiked;
  final int likesCount;
  final VoidCallback onLikeTap;

  final int commentsCount;
  final VoidCallback onCommentTap;

  final bool isReposted;
  final int repostsCount;
  final VoidCallback? onRepostTap;

  final bool isSaved;
  final VoidCallback onSaveTap;

  final EdgeInsetsGeometry? padding;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final resolvedPadding = padding ??
        (compact
            ? const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.sm,
                AppSpacing.sm,
              )
            : const EdgeInsets.fromLTRB(
                AppSpacing.cardPadding,
                AppSpacing.xs,
                AppSpacing.cardPadding,
                AppSpacing.sm,
              ));
    final gap = compact ? AppSpacing.sm : AppSpacing.md;
    final iconSize = compact ? AppIconSize.inline : AppIconSize.control;

    final leftActions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SocialBarButton(
          svgAsset: isLiked ? SleraIcons.heartFill : SleraIcons.heart,
          label: '$likesCount',
          color: isLiked ? ext.errorText : null,
          iconSize: iconSize,
          compact: compact,
          onTap: onLikeTap,
        ),
        SizedBox(width: gap),
        _SocialBarButton(
          svgAsset: SleraIcons.chat_bubble,
          label: '$commentsCount',
          iconSize: iconSize,
          compact: compact,
          onTap: onCommentTap,
        ),
        if (onRepostTap != null) ...[
          SizedBox(width: gap),
          _SocialBarButton(
            svgAsset: isReposted ? SleraIcons.repostFill : SleraIcons.repost,
            label: '$repostsCount',
            color: isReposted ? ext.successText : null,
            iconSize: iconSize,
            compact: compact,
            onTap: onRepostTap!,
          ),
        ],
      ],
    );

    return Padding(
      padding: resolvedPadding,
      child: Row(
        children: [
          if (compact) ...[
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: leftActions,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ] else ...[
            leftActions,
            const Spacer(),
          ],
          _SocialBarButton(
            svgAsset: isSaved ? SleraIcons.bookmarkFill : SleraIcons.bookmark,
            label: '',
            color: isSaved ? ext.primaryText : null,
            iconSize: iconSize,
            compact: compact,
            onTap: onSaveTap,
          ),
        ],
      ),
    );
  }
}

class _SocialBarButton extends StatelessWidget {
  const _SocialBarButton({
    required this.svgAsset,
    required this.label,
    this.color,
    required this.iconSize,
    required this.compact,
    required this.onTap,
  });

  final String svgAsset;
  final String label;
  final Color? color;
  final double iconSize;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smRadius,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.xxs : AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon.svg(
              svgAsset,
              size: iconSize,
              color: color ?? ext.textSecondary,
            ),
            if (label.isNotEmpty) ...[
              SizedBox(width: compact ? AppSpacing.xxs : AppSpacing.xs),
              Text(
                label,
                style: (compact
                        ? AppTypography.labelSmall
                        : AppTypography.labelMedium)
                    .copyWith(
                      color: color ?? ext.textSecondary,
                      fontWeight: FontWeight.w600,
                    )
                    .tabularFigures(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

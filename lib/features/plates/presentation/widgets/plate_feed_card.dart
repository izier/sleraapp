import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/sharing/share_card_service.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/social/social_action_bar.dart';
import '../../../../shared/widgets/social/threaded_comments_sheet.dart';
import '../../../../shared/widgets/text/translatable_text_block.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../cooking/presentation/widgets/step_youtube_embed.dart';
import '../../../home/domain/services/user_feed_affinity_service.dart';
import '../../../home/presentation/widgets/recipe_card.dart'
    show recipeTotalDurationLabel;
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_cost_provider.dart';
import '../../../social/presentation/providers/repost_provider.dart';
import '../../../social/presentation/widgets/report_sheet.dart';
import '../../domain/entities/plate_post.dart';
import '../providers/plate_providers.dart';
import 'share_plate_sheet.dart';
import 'slera_cook_card_canvas.dart';

/// Social Post card supporting standalone text/photo updates & Q&A, optional
/// quoted recipe box, optional star rating, Like, Comment, Repost (public only),
/// Save, and public Share.
class PlateFeedCard extends ConsumerStatefulWidget {
  const PlateFeedCard({
    super.key,
    required this.plate,
    this.onDelete,
    this.compact = false,
  });

  final PlatePost plate;
  final VoidCallback? onDelete;
  final bool compact;

  @override
  ConsumerState<PlateFeedCard> createState() => _PlateFeedCardState();
}

class _PlateFeedCardState extends ConsumerState<PlateFeedCard> {
  final PageController _photoController = PageController();
  int _photoIndex = 0;

  @override
  void dispose() {
    _photoController.dispose();
    super.dispose();
  }

  Future<void> _openCookCardPreview(
    BuildContext context,
    PlatePost plate,
  ) async {
    final t = AppLocalizations.of(context)!;
    final personalization = ref.read(personalizationProvider).asData?.value;
    final pantryLines =
        ref.read(pantryLinesProvider).asData?.value ?? const <PantryLine>[];

    Recipe? quoted;
    RecipeCostState? recipeCost;
    if (plate.hasAttachedRecipe) {
      quoted = ref.read(quotedRecipeProvider(plate.recipeId!)).asData?.value;
      if (quoted == null) {
        try {
          quoted = await ref.read(quotedRecipeProvider(plate.recipeId!).future);
        } catch (_) {}
      }
      if (quoted != null) {
        final costReq = RecipeCostRequest.forRecipe(
          quoted,
          region: personalization?.region,
          currency: personalization?.currency,
        );
        recipeCost = ref.read(recipeCostProvider(costReq));
      }
    }

    if (!context.mounted) return;
    final photos = plate.effectivePhotoUrls;
    final cardData = buildInMemoryCookCardData(
      t: t,
      fallbackTitle: plate.recipeTitle?.trim().isNotEmpty == true
          ? plate.recipeTitle!.trim()
          : (plate.caption.trim().isNotEmpty
                ? plate.caption.trim()
                : plate.authorName),
      photoUrl: photos.isNotEmpty ? photos.first : null,
      recipe: quoted,
      recipeCost: recipeCost,
      pantryLines: pantryLines,
      personalization: personalization,
      rating: plate.hasRating ? plate.rating : null,
      tweakNote: plate.tweakNote,
      authorName: plate.authorName,
      sharePlateId: plate.isPublic ? plate.id : null,
      shareCaption: plate.caption.trim().isNotEmpty ? plate.caption.trim() : null,
    );

    await SleraCookCardPreviewSheet.show(context, data: cardData);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final plate = widget.plate;
    final compact = widget.compact;
    final dateLabel = DateFormat.MMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(plate.createdAt);
    final currentUserId = ref.watch(currentUserIdProvider);
    final isOwner = currentUserId != null && currentUserId == plate.userId;

    final override = ref.watch(
      plateSocialOverridesProvider.select((map) => map[plate.id]),
    );
    final streamedLiked =
        ref.watch(plateLikedByMeProvider(plate.id)).asData?.value ?? false;
    final isLiked = override?.isLiked ?? streamedLiked;
    final likesCount = resolveDisplayedSocialCount(
      serverCount: plate.likeCount,
      delta: override?.likesDelta ?? 0,
      isActive: isLiked,
    );
    final commentsCount = math.max(
      0,
      plate.commentsCount + (override?.commentsDelta ?? 0),
    );
    final streamedSaved = ref.watch(
      userSavedPostIdsProvider.select(
        (asyncIds) => asyncIds.asData?.value.contains(plate.id),
      ),
    );
    final isSaved = override?.isSaved ?? streamedSaved ?? false;
    final streamedReposted =
        ref.watch(isItemRepostedProvider(plate.id)).asData?.value ?? false;
    final isReposted = override?.isReposted ?? streamedReposted;
    final repostsCount = resolveDisplayedSocialCount(
      serverCount: plate.repostsCount,
      delta: override?.repostsDelta ?? 0,
      isActive: isReposted,
    );
    final photos = plate.effectivePhotoUrls;

    return SleraCard.elevated(
      padding: compact
          ? const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.sm,
            )
          : const EdgeInsets.fromLTRB(
              AppSpacing.cardPadding,
              AppSpacing.md,
              AppSpacing.cardPadding,
              AppSpacing.sm,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: plate.userId.isEmpty
                      ? null
                      : () => context.push(
                          RouteNames.userProfilePath(plate.userId),
                        ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      UserAvatar(
                        url: plate.authorAvatarUrl,
                        radius: compact ? 15 : 18,
                      ),
                      SizedBox(width: compact ? AppSpacing.xs : AppSpacing.sm),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              plate.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.subheadlineEmphasized
                                  .copyWith(color: ext.textPrimary),
                            ),
                            Text(
                              dateLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption2.copyWith(
                                color: ext.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (plate.hasRating) ...[
                const SizedBox(width: AppSpacing.xs),
                SleraBadge(
                  label: '${plate.rating!.round()}',
                  tone: SleraBadgeTone.warning,
                  icon: AppIcons.star,
                  compact: true,
                ),
              ],
              if (!plate.isPublic) ...[
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  flex: 0,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 96),
                    child: SleraBadge(
                      label: t.plateVisibilityPrivate,
                      tone: SleraBadgeTone.neutral,
                      compact: true,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.xs),
              SleraIconButton.ghost(
                appIcon: AppIcons.more,
                size: SleraIconButtonSize.small,
                iconColor: ext.textSecondary,
                tooltip: t.menu,
                onPressed: () => AppBottomSheet.showActionMenu(
                  context: context,
                  items: [
                    if (plate.isPublic)
                      SleraActionSheetItem(
                        title: t.sharePlateAction,
                        appIcon: AppIcons.share,
                        onTap: () => ShareCardService.sharePlate(
                          context,
                          plateId: plate.id,
                          recipeTitle: plate.recipeTitle,
                          authorName: plate.authorName,
                          caption: plate.caption,
                        ),
                      ),
                    if (plate.isPublic || isOwner)
                      SleraActionSheetItem(
                        title: t.shareCookCardAction,
                        appIcon: AppIcons.camera,
                        onTap: () => _openCookCardPreview(context, plate),
                      ),
                    if (isOwner) ...[
                      SleraActionSheetItem(
                        title: t.edit,
                        appIcon: AppIcons.edit,
                        onTap: () => SharePlateSheet.show(
                          context,
                          recipeId: plate.recipeId,
                          recipeTitle: plate.recipeTitle,
                          initialPlate: plate,
                        ),
                      ),
                      SleraActionSheetItem(
                        title: t.delete,
                        appIcon: AppIcons.delete,
                        destructive: true,
                        onTap: () async {
                          if (widget.onDelete != null) {
                            widget.onDelete!();
                            return;
                          }
                          final confirmed =
                              await AdaptiveDialog.showConfirmation(
                                context: context,
                                title: t.delete,
                                message: t.deletePostConfirmation,
                                confirmText: t.delete,
                                isDestructive: true,
                              );
                          if (confirmed == true) {
                            await ref
                                .read(plateRepositoryProvider)
                                .deletePlate(plate.id);
                            ref.invalidate(publicPlatesProvider);
                            ref.invalidate(followingPlatesProvider);
                          }
                        },
                      ),
                    ] else
                      SleraActionSheetItem(
                        title: t.reportContent,
                        appIcon: AppIcons.flag,
                        onTap: () => ReportSheet.show(
                          context: context,
                          contentId: plate.id,
                          contentType: 'post',
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (plate.caption.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            TranslatableTextBlock(
              text: plate.caption,
              maxLines: compact ? 2 : 4,
              style: AppTypography.body.copyWith(color: ext.textPrimary),
            ),
          ],
          if (plate.tweakNote != null && plate.tweakNote!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: ext.tonalBg,
                borderRadius: AppRadius.smRadius,
                border: Border.all(color: ext.tonalBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.plateTweakPrefix,
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: ext.primaryText,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  TranslatableTextBlock(
                    text: plate.tweakNote!,
                    maxLines: compact ? 2 : 4,
                    compact: true,
                    style: AppTypography.caption1.copyWith(
                      color: ext.primaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (photos.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: AppRadius.mediaRadius,
              child: AspectRatio(
                aspectRatio: compact ? 16 / 10 : 4 / 3,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (photos.length == 1)
                      RecipeImage(
                        url: photos.first,
                        width: double.infinity,
                        enableFullscreen: true,
                        galleryUrls: photos,
                        borderRadius: AppRadius.mediaRadius,
                      )
                    else
                      PageView.builder(
                        controller: _photoController,
                        physics: const BouncingScrollPhysics(),
                        itemCount: photos.length,
                        onPageChanged: (index) =>
                            setState(() => _photoIndex = index),
                        itemBuilder: (context, index) {
                          return RecipeImage(
                            url: photos[index],
                            width: double.infinity,
                            enableFullscreen: true,
                            galleryUrls: photos,
                            borderRadius: AppRadius.mediaRadius,
                          );
                        },
                      ),
                    if (photos.length > 1) ...[
                      Positioned(
                        top: AppSpacing.sm,
                        right: AppSpacing.sm,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xxs,
                          ),
                          decoration: const BoxDecoration(
                            color: AppColors.overlayMid,
                            borderRadius: AppRadius.pillRadius,
                          ),
                          child: Text(
                            '${_photoIndex + 1}/${photos.length}',
                            style: AppTypography.caption2Emphasized.copyWith(
                              color: AppColors.textOnDark,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: AppSpacing.sm,
                        left: AppSpacing.lg,
                        right: AppSpacing.lg,
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < photos.length; i++)
                                  Container(
                                    width: i == _photoIndex ? 14 : 6,
                                    height: 6,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: i == _photoIndex
                                          ? AppColors.textOnDark
                                          : AppColors.textOnDark.withValues(
                                              alpha: 0.45,
                                            ),
                                      borderRadius: AppRadius.pillRadius,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (plate.hasAttachedRecipe) ...[
            const SizedBox(height: AppSpacing.sm),
            _QuotedRecipeBox(
              recipeId: plate.recipeId!,
              fallbackTitle: plate.recipeTitle ?? t.recipe,
              compact: compact,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          SocialActionBar(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            compact: compact,
            isLiked: isLiked,
            likesCount: likesCount,
            onLikeTap: () {
              if (!requireSignedInUser(context, ref)) return;
              togglePlateLikeAction(ref, plate, isLiked);
            },
            commentsCount: commentsCount,
            onCommentTap: () {
              ref
                  .read(userFeedAffinityServiceProvider)
                  .recordPostInteraction(plate, weight: 2.0);
              ThreadedCommentsSheet.showForPost(
                context,
                postId: plate.id,
              );
            },
            isReposted: isReposted,
            repostsCount: repostsCount,
            onRepostTap: !plate.isPublic
                ? null
                : () async {
                    if (!requireSignedInUser(context, ref)) return;
                    final titleFallback = plate.recipeTitle?.isNotEmpty == true
                        ? plate.recipeTitle!
                        : (plate.caption.isNotEmpty
                              ? plate.caption
                              : plate.authorName);
                    final added = await ref
                        .read(repostControllerProvider)
                        .toggleRepost(
                          targetId: plate.id,
                          targetType: 'post',
                          targetTitle: titleFallback,
                          targetImageUrl:
                              photos.isNotEmpty ? photos.first : null,
                          originalAuthorId: plate.userId,
                          originalAuthorName: plate.authorName,
                        );
                    if (added) {
                      await ref
                          .read(userFeedAffinityServiceProvider)
                          .recordPostInteraction(plate, weight: 5.0);
                    }
                    if (context.mounted) {
                      if (added) {
                        SleraToast.success(context, t.repostPostSuccess);
                      } else {
                        SleraToast.info(context, t.repostRemoved);
                      }
                    }
                  },
            isSaved: isSaved,
            onSaveTap: () {
              if (!requireSignedInUser(context, ref)) return;
              togglePostSaveAction(ref, plate, isSaved);
            },
          ),
        ],
      ),
    );
  }
}

class _QuotedRecipeBox extends ConsumerWidget {
  const _QuotedRecipeBox({
    required this.recipeId,
    required this.fallbackTitle,
    this.compact = false,
  });

  final String recipeId;
  final String fallbackTitle;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final recipeAsync = ref.watch(quotedRecipeProvider(recipeId));
    final quoted = recipeAsync.asData?.value;

    final title = quoted?.title.isNotEmpty == true
        ? quoted!.title
        : fallbackTitle;
    final imageUrl = quoted == null
        ? null
        : (quoted.mainImageUrl ??
              quoted.thumbnailUrl ??
              (quoted.imageUrls.isNotEmpty ? quoted.imageUrls.first : null) ??
              youtubeVideoThumbnailUrl(quoted.videoUrl ?? quoted.sourceUrl));
    final authorLabel = quoted?.sourceAuthor ?? quoted?.authorName;
    final duration = quoted != null ? recipeTotalDurationLabel(t, quoted) : null;

    return InkWell(
      onTap: () => context.push(RouteNames.recipeDetailPath(recipeId)),
      borderRadius: AppRadius.mdRadius,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: ext.surfaceAltColor,
          borderRadius: AppRadius.mdRadius,
          border: Border.all(color: ext.borderHairline),
        ),
        child: Row(
          children: [
            if (imageUrl != null && imageUrl.isNotEmpty) ...[
              RecipeImage(
                url: imageUrl,
                width: compact ? 48 : 56,
                height: compact ? 48 : 56,
                borderRadius: AppRadius.smRadius,
              ),
              const SizedBox(width: AppSpacing.sm),
            ] else ...[
              Container(
                width: compact ? 44 : 52,
                height: compact ? 44 : 52,
                decoration: BoxDecoration(
                  color: ext.tonalBg,
                  borderRadius: AppRadius.smRadius,
                ),
                child: Center(
                  child: AppIcon(
                    AppIcons.cook,
                    size: AppIconSize.control,
                    color: ext.primaryText,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (authorLabel != null && authorLabel.isNotEmpty) ...[
                        Flexible(
                          child: Text(
                            t.byAuthor(authorLabel),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption2.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                        ),
                      ],
                      if (quoted != null && quoted.ratingCount > 0) ...[
                        if (authorLabel != null && authorLabel.isNotEmpty)
                          Text(
                            ' · ',
                            style: AppTypography.caption2.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                        const AppIcon(
                          AppIcons.star,
                          selected: true,
                          color: AppColors.star,
                          size: AppIconSize.micro,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          quoted.ratingAverage.toStringAsFixed(1),
                          style: AppTypography.caption2Emphasized.copyWith(
                            color: ext.textPrimary,
                          ),
                        ),
                      ],
                      if (duration != null) ...[
                        if ((authorLabel != null && authorLabel.isNotEmpty) ||
                            (quoted != null && quoted.ratingCount > 0))
                          Text(
                            ' · ',
                            style: AppTypography.caption2.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                        Flexible(
                          child: Text(
                            duration,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption2.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            AppIcon(
              AppIcons.arrowRight,
              size: AppIconSize.inline,
              color: ext.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

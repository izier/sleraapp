import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/shared/widgets/layout/app_empty_state.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';
import 'package:slera/shared/widgets/media/recipe_image.dart';
import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../app/router/route_names.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/sharing/share_card_service.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/social/threaded_comments_sheet.dart';
import '../../../../shared/widgets/text/translatable_text_block.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../plates/domain/entities/plate_post.dart';
import '../../../plates/presentation/providers/plate_providers.dart';
import '../../../plates/presentation/widgets/share_plate_sheet.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../../social/presentation/widgets/report_sheet.dart';
import '../../domain/entities/recipe_rating.dart';
import '../providers/recipe_provider.dart';

class _CookReviewEntry {
  const _CookReviewEntry({
    required this.id,
    required this.recipeId,
    required this.recipeTitle,
    required this.userId,
    required this.username,
    this.avatarUrl,
    this.rating,
    required this.caption,
    this.tweakNote,
    required this.imageUrls,
    required this.createdAt,
    this.cookCountAtTime = 0,
    this.plate,
    this.legacyRating,
  });

  final String id;
  final String recipeId;
  final String recipeTitle;
  final String userId;
  final String username;
  final String? avatarUrl;
  final double? rating;
  final String caption;
  final String? tweakNote;
  final List<String> imageUrls;
  final DateTime createdAt;
  final int cookCountAtTime;
  final PlatePost? plate;
  final RecipeRating? legacyRating;
}

class RatingListSheet extends ConsumerWidget {
  const RatingListSheet({
    super.key,
    required this.recipeId,
    this.recipeTitle = 'Recipe',
  });

  final String recipeId;
  final String recipeTitle;

  static void show(
    BuildContext context,
    String recipeId, {
    String recipeTitle = 'Recipe',
  }) {
    AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.plateRatingsAndPlates,
      useNavbarPadding: true,
      child: RatingListSheet(recipeId: recipeId, recipeTitle: recipeTitle),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final parentRecipeId = recipeId.contains('_var_')
        ? recipeId.split('_var_').first
        : recipeId;

    final ratingsAsync = ref.watch(recipeRatingsProvider(parentRecipeId));
    final platesAsync = ref.watch(recipePlatesProvider(parentRecipeId));

    if (ratingsAsync.isLoading && !ratingsAsync.hasValue && platesAsync.isLoading) {
      return const Center(child: AppleLoadingIndicator());
    }

    if (ratingsAsync.hasError && !ratingsAsync.hasValue && platesAsync.hasError) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: AppEmptyState.error(title: t.unableToLoadReviews),
      );
    }

    final ratings = ratingsAsync.asData?.value ?? const <RecipeRating>[];
    final plates = platesAsync.asData?.value ?? const <PlatePost>[];
    final user = ref.watch(authStateProvider).value;
    final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};
    final following =
        ref.watch(followingProvider(user?.id ?? '')).value ?? const [];
    final followingIds = following.map((f) => f.id).toSet();

    final entries = <_CookReviewEntry>[
      for (final plate in plates)
        if (!blockedUsers.contains(plate.userId))
          _CookReviewEntry(
            id: plate.id,
            recipeId: parentRecipeId,
            recipeTitle: (plate.recipeTitle?.isNotEmpty == true)
                ? plate.recipeTitle!
                : recipeTitle,
            userId: plate.userId,
            username: plate.authorName,
            avatarUrl: plate.authorAvatarUrl,
            rating: plate.rating,
            caption: plate.caption,
            tweakNote: plate.tweakNote,
            imageUrls: plate.effectivePhotoUrls,
            createdAt: plate.createdAt,
            plate: plate,
          ),
    ];

    for (final r in ratings) {
      if (blockedUsers.contains(r.userId)) continue;
      final duplicatedByPlate = plates.any((p) {
        if (p.userId != r.userId || !p.hasRating) return false;
        if (p.rating!.round() != r.rating.round()) return false;
        final diffMinutes =
            p.createdAt.difference(r.createdAt).inMinutes.abs();
        return diffMinutes <= 5 &&
            p.caption.trim() == r.comment.trim();
      });
      if (duplicatedByPlate) continue;
      entries.add(
        _CookReviewEntry(
          id: r.id,
          recipeId: parentRecipeId,
          recipeTitle: recipeTitle,
          userId: r.userId,
          username: r.username,
          avatarUrl: r.avatarUrl,
          rating: r.rating,
          caption: r.comment,
          tweakNote: r.notes,
          imageUrls: r.imageUrls,
          createdAt: r.createdAt,
          cookCountAtTime: r.cookCountAtTime,
          legacyRating: r,
        ),
      );
    }

    if (entries.isEmpty) {
      return Center(
        child: AppEmptyState(
          iconPair: AppIcons.star,
          title: t.noPlatesYet,
          message: t.beFirstToPostPlate,
          compact: true,
        ),
      );
    }

    entries.sort((a, b) {
      if (user != null) {
        if (a.userId == user.id && b.userId != user.id) return -1;
        if (b.userId == user.id && a.userId != user.id) return 1;
      }
      final aFollowed = followingIds.contains(a.userId);
      final bFollowed = followingIds.contains(b.userId);
      if (aFollowed && !bFollowed) return -1;
      if (bFollowed && !aFollowed) return 1;
      return b.createdAt.compareTo(a.createdAt);
    });

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          _UnifiedReviewRow(entry: entries[i]),
          if (i < entries.length - 1) const Divider(height: 1),
        ],
      ],
    );
  }
}

class _UnifiedReviewRow extends ConsumerWidget {
  const _UnifiedReviewRow({required this.entry});
  final _CookReviewEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final profileAsync = ref.watch(userProfileProvider(entry.userId));
    final profile = profileAsync.value;
    final plate = entry.plate;

    final plateOverride = plate != null
        ? ref.watch(
            plateSocialOverridesProvider.select((map) => map[plate.id]),
          )
        : null;
    final streamedLike = plate != null
        ? ref.watch(plateLikedByMeProvider(plate.id)).asData?.value ?? false
        : false;
    final isLiked = plateOverride?.isLiked ?? streamedLike;
    final likesCount = plate != null
        ? math.max(0, plate.likeCount + (plateOverride?.likesDelta ?? 0))
        : 0;
    final commentsCount = plate != null
        ? math.max(0, plate.commentsCount + (plateOverride?.commentsDelta ?? 0))
        : 0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              Navigator.pop(context);
              context.push(RouteNames.userProfilePath(entry.userId));
            },
            customBorder: const CircleBorder(),
            child: UserAvatar(
              url: profile?.avatarUrl ?? entry.avatarUrl,
              radius: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          Navigator.pop(context);
                          context.push(
                            RouteNames.userProfilePath(entry.userId),
                          );
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                profile != null && profile.username.isNotEmpty
                                    ? '@${profile.username}'
                                    : (entry.username.startsWith('@')
                                          ? entry.username
                                          : '@${entry.username}'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.footnoteEmphasized
                                    .copyWith(color: ext.primaryText),
                              ),
                            ),
                            if (profile != null &&
                                profile.subscriptionTier.name != 'free') ...[
                              const SizedBox(width: AppSpacing.xs),
                              UserTierBadge(
                                tier: profile.subscriptionTier,
                                size: 14,
                              ),
                            ],
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              '· ${_formatDate(entry.createdAt)}',
                              style: AppTypography.labelSmall.copyWith(
                                color: ext.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _ReviewMenuButton(entry: entry),
                  ],
                ),
                if (entry.rating != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: List.generate(5, (i) {
                      return AppIcon(
                        AppIcons.star,
                        selected: i < entry.rating!,
                        size: AppIconSize.micro,
                        color: i < entry.rating!
                            ? ext.starColor
                            : ext.borderHairline,
                      );
                    }),
                  ),
                ],
                if (entry.caption.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  TranslatableTextBlock(
                    text: entry.caption,
                    maxLines: 4,
                    compact: true,
                    style: AppTypography.subheadline.copyWith(
                      color: ext.textPrimary,
                      height: 1.35,
                    ),
                  ),
                ],
                if (entry.tweakNote != null &&
                    entry.tweakNote!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  SleraCard.filled(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    borderRadius: AppRadius.md,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AppIcon(
                              AppIcons.edit,
                              size: AppIconSize.micro,
                              color: ext.primaryText,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              t.plateTweakPrefix,
                              style: AppTypography.footnoteEmphasized.copyWith(
                                color: ext.primaryText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TranslatableTextBlock(
                          text: entry.tweakNote!,
                          maxLines: 3,
                          compact: true,
                          style: AppTypography.footnote.copyWith(
                            fontStyle: FontStyle.italic,
                            color: ext.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (entry.imageUrls.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 112,
                    child: ListView.builder(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: entry.imageUrls.length,
                      itemBuilder: (context, i) {
                        return Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: RecipeImage(
                            url: entry.imageUrls[i],
                            width: 112,
                            height: 112,
                            borderRadius: AppRadius.mdRadius,
                            enableFullscreen: true,
                            galleryUrls: entry.imageUrls,
                          ),
                        );
                      },
                    ),
                  ),
                ],
                if (entry.cookCountAtTime > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      t.cookedCountTimes(entry.cookCountAtTime),
                      style: AppTypography.caption1.copyWith(
                        color: ext.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                if (plate != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      _InlineActionButton(
                        svgAsset: isLiked
                            ? SleraIcons.heartFill
                            : SleraIcons.heart,
                        label: likesCount > 0 ? '$likesCount' : t.like,
                        color: isLiked ? ext.errorText : null,
                        onTap: () {
                          if (!requireSignedInUser(context, ref)) return;
                          togglePlateLikeAction(ref, plate, isLiked);
                        },
                      ),
                      const SizedBox(width: AppSpacing.md),
                      _InlineActionButton(
                        svgAsset: SleraIcons.chat_bubble,
                        label: commentsCount > 0
                            ? '$commentsCount'
                            : t.comments,
                        onTap: () => ThreadedCommentsSheet.showForPost(
                          context,
                          postId: plate.id,
                        ),
                      ),
                      if (plate.isPublic) ...[
                        const SizedBox(width: AppSpacing.md),
                        _InlineActionButton(
                          svgAsset: SleraIcons.share,
                          label: t.share,
                          onTap: () => ShareCardService.sharePlate(
                            context,
                            plateId: plate.id,
                            recipeTitle: plate.recipeTitle,
                            authorName: plate.authorName,
                            caption: plate.caption,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) return '${math.max(1, diff.inMinutes)}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${dt.day}/${dt.month}/${dt.year.toString().substring(2)}';
  }
}

class _InlineActionButton extends StatelessWidget {
  const _InlineActionButton({
    required this.svgAsset,
    required this.label,
    this.color,
    required this.onTap,
  });

  final String svgAsset;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon.svg(
              svgAsset,
              size: AppIconSize.xs,
              color: color ?? ext.textSecondary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: color ?? ext.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewMenuButton extends ConsumerWidget {
  const _ReviewMenuButton({required this.entry});
  final _CookReviewEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(currentUserIdProvider);
    final isOwner = currentUserId == entry.userId;

    return SleraIconButton.ghost(
      appIcon: AppIcons.more,
      size: SleraIconButtonSize.small,
      tooltip: AppLocalizations.of(context)!.menu,
      onPressed: () {
        final t = AppLocalizations.of(context)!;
        AppBottomSheet.showActionMenu(
          context: context,
          items: [
            if (isOwner) ...[
              SleraActionSheetItem(
                title: t.edit,
                appIcon: AppIcons.edit,
                onTap: () {
                  SharePlateSheet.show(
                    context,
                    recipeId: entry.recipeId,
                    recipeTitle: entry.recipeTitle,
                    initialPlate: entry.plate,
                    initialRating: entry.legacyRating,
                    startWithRating: entry.rating != null,
                  );
                },
              ),
              SleraActionSheetItem(
                title: t.delete,
                appIcon: AppIcons.delete,
                destructive: true,
                onTap: () async {
                  final confirmed = await AdaptiveDialog.showConfirmation(
                    context: context,
                    title: t.deleteRating,
                    message: t.deleteRatingConfirmation,
                    confirmText: t.delete,
                    isDestructive: true,
                  );
                  if (confirmed == true) {
                    if (entry.plate != null) {
                      await ref
                          .read(plateRepositoryProvider)
                          .deletePlate(entry.plate!.id);
                      ref.invalidate(recipePlatesProvider(entry.recipeId));
                    }
                    if (entry.legacyRating != null) {
                      await ref
                          .read(socialActionsProvider.notifier)
                          .deleteRating(entry.legacyRating!.id);
                    }
                  }
                },
              ),
            ] else ...[
              SleraActionSheetItem(
                title: t.reportContent,
                appIcon: AppIcons.flag,
                onTap: () {
                  ReportSheet.show(
                    context: context,
                    contentId: entry.id,
                    contentType: entry.plate != null ? 'post' : 'rating',
                  );
                },
              ),
              SleraActionSheetItem(
                title: t.blockUser,
                appIcon: AppIcons.block,
                destructive: true,
                onTap: () async {
                  await ref
                      .read(socialActionsProvider.notifier)
                      .blockUser(entry.userId);
                  if (context.mounted) {
                    SleraToast.info(
                      context,
                      t.userBlocked,
                      actionLabel: t.blockedUsers,
                      openRoute: RouteNames.blockedUsers,
                    );
                  }
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

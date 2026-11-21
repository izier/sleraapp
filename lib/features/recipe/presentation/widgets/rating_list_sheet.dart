import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';
import 'package:slera/shared/widgets/media/recipe_image.dart';
import 'package:slera/shared/widgets/layout/app_empty_state.dart';
import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/menus/slera_menu_item.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../../social/presentation/widgets/report_sheet.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../domain/entities/recipe_rating.dart';
import 'rating_sheet.dart';

class RatingListSheet extends ConsumerWidget {
  const RatingListSheet({super.key, required this.recipeId});
  final String recipeId;

  static void show(BuildContext context, String recipeId) {
    AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.cookRatings,
      useNavbarPadding: true,
      child: RatingListSheet(recipeId: recipeId),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final parentRecipeId = recipeId.contains('_var_')
        ? recipeId.split('_var_').first
        : recipeId;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('recipe_ratings')
          .where('recipeId', isEqualTo: parentRecipeId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .handleError((error) {
            if (error is FirebaseException &&
                error.code == 'failed-precondition') {
              debugPrint('\n\n[Firestore Index Required]\n$error\n\n');
            }
          }),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: AppEmptyState.error(title: t.unableToLoadReviews),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: AppleLoadingIndicator());
        }

        final ratings =
            snapshot.data?.docs
                .map((doc) => RecipeRating.fromMap(doc.id, doc.data()))
                .toList() ??
            [];

        if (ratings.isEmpty) {
          return Center(
            child: AppEmptyState(
              iconPair: AppIcons.star,
              title: t.noReviewsYet,
              message:
                  'Be the first to share your experience cooking this recipe!',
              compact: true,
            ),
          );
        }

        // Item 8: Prioritize my ratings and followed user ratings
        final user = ref.read(authStateProvider).value;
        final blockedUsers = ref.watch(blockedUsersProvider).value ?? {};
        final following =
            ref.watch(followingProvider(user?.id ?? '')).value ?? [];
        final followingIds = following.map((f) => f.id).toSet();

        final filteredRatings = ratings
            .where((r) => !blockedUsers.contains(r.userId))
            .toList();

        final sortedRatings = List<RecipeRating>.from(filteredRatings);
        sortedRatings.sort((a, b) {
          // 1. My ratings first
          if (user != null) {
            if (a.userId == user.id && b.userId != user.id) return -1;
            if (b.userId == user.id && a.userId != user.id) return 1;
          }

          // 2. Followed users next
          final aFollowed = followingIds.contains(a.userId);
          final bFollowed = followingIds.contains(b.userId);
          if (aFollowed && !bFollowed) return -1;
          if (bFollowed && !aFollowed) return 1;

          // 3. Then by date (already sorted by query, but sort is stable)
          return 0;
        });

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: sortedRatings
              .map((rating) => _RatingItem(rating: rating))
              .toList(),
        );
      },
    );
  }
}

class _RatingItem extends ConsumerWidget {
  const _RatingItem({required this.rating});
  final RecipeRating rating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final profileAsync = ref.watch(userProfileProvider(rating.userId));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              Navigator.pop(context);
              context.push(RouteNames.userProfilePath(rating.userId));
            },
            child: UserAvatar(
              url: profileAsync.value?.avatarUrl ?? rating.avatarUrl,
              radius: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          Navigator.pop(context);
                          context.push(
                            RouteNames.userProfilePath(rating.userId),
                          );
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                profileAsync.value != null
                                    ? '@${profileAsync.value!.username}'
                                    : '@${rating.username}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.subheadlineEmphasized
                                    .copyWith(color: ext.primaryText),
                              ),
                            ),
                            if (profileAsync.value != null) ...[
                              const SizedBox(width: AppSpacing.xs),
                              UserTierBadge(
                                tier: profileAsync.value!.subscriptionTier,
                                size: AppIconSize.xs,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      _formatDate(rating.createdAt),
                      style: AppTypography.caption2.copyWith(
                        color: ext.textTertiary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _RatingMenuButton(rating: rating),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Row(
                  children: List.generate(5, (i) {
                    return AppIcon(
                      AppIcons.star,
                      selected: i < rating.rating,
                      size: AppIconSize.micro,
                      color: i < rating.rating
                          ? ext.starColor
                          : ext.borderHairline,
                    );
                  }),
                ),
                if (rating.comment.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    rating.comment,
                    style: AppTypography.subheadline.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ],
                if (rating.notes != null && rating.notes!.isNotEmpty) ...[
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
                              t.notes,
                              style: AppTypography.footnoteEmphasized.copyWith(
                                color: ext.primaryText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          rating.notes!,
                          style: AppTypography.footnote.copyWith(
                            fontStyle: FontStyle.italic,
                            color: ext.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (rating.imageUrls.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 120,
                    child: ListView.builder(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: rating.imageUrls.length,
                      itemBuilder: (context, i) {
                        return Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: RecipeImage(
                            url: rating.imageUrls[i],
                            width: 120,
                            height: 120,
                            borderRadius: AppRadius.mdRadius,
                            enableFullscreen: true,
                            galleryUrls: rating.imageUrls,
                          ),
                        );
                      },
                    ),
                  ),
                ],
                if (rating.cookCountAtTime > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs6),
                    child: Text(
                      t.cookedCountTimes(rating.cookCountAtTime),
                      style: AppTypography.footnoteEmphasized.copyWith(
                        color: ext.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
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
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${dt.day}/${dt.month}/${dt.year.toString().substring(2)}';
  }
}

class _RatingMenuButton extends ConsumerWidget {
  const _RatingMenuButton({required this.rating});
  final RecipeRating rating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final currentUser = ref.watch(authStateProvider).value;
    final isOwner = currentUser?.id == rating.userId;

    return PopupMenuButton<String>(
      icon: AppIcon(
        AppIcons.ellipsisVertical,
        size: AppIconSize.xs,
        color: ext.textSecondary,
      ),
      onSelected: (value) async {
        final t = AppLocalizations.of(context)!;
        if (value == 'edit') {
          RatingSheet.show(
            context,
            rating.recipeId,
            'Recipe',
            initialRating: rating,
          );
        } else if (value == 'delete') {
          final confirmed = await AdaptiveDialog.showConfirmation(
            context: context,
            title: t.deleteRating,
            message: t.deleteRatingConfirmation,
            confirmText: t.delete,
            isDestructive: true,
          );
          if (confirmed == true) {
            await ref
                .read(socialActionsProvider.notifier)
                .deleteRating(rating.id);
          }
        } else if (value == 'report') {
          ReportSheet.show(
            context: context,
            contentId: rating.id,
            contentType: 'rating',
          );
        } else if (value == 'block') {
          await ref
              .read(socialActionsProvider.notifier)
              .blockUser(rating.userId);
          if (context.mounted) {
            SleraToast.info(
              context,
              t.userBlocked,
              actionLabel: t.blockedUsers,
              openRoute: RouteNames.blockedUsers,
            );
          }
        }
      },
      itemBuilder: (context) {
        final t = AppLocalizations.of(context)!;
        return [
          if (isOwner) ...[
            SleraPopupMenuItem<String>(
              value: 'edit',
              appIcon: AppIcons.edit,
              text: t.edit,
            ),
            SleraPopupMenuItem<String>(
              value: 'delete',
              appIcon: AppIcons.delete,
              text: t.delete,
              isDestructive: true,
            ),
          ] else ...[
            SleraPopupMenuItem<String>(
              value: 'report',
              appIcon: AppIcons.flag,
              text: t.reportContent,
            ),
            SleraPopupMenuItem<String>(
              value: 'block',
              appIcon: AppIcons.block,
              text: t.blockUser,
              isDestructive: true,
            ),
          ],
        ];
      },
    );
  }
}

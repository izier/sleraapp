import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:slera/shared/widgets/media/recipe_image.dart';
import 'package:slera/shared/widgets/layout/app_empty_state.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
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
    final theme = Theme.of(context);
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
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                'Unable to load reviews. Check console for index requirement.',
                textAlign: TextAlign.center,
                style: AppTypography.subheadline.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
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
          return const Center(
            child: AppEmptyState(
              icon: CupertinoIcons.star,
              title: 'No reviews yet',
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
    final theme = Theme.of(context);
    final profileAsync = ref.watch(userProfileProvider(rating.userId));

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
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
                                    .copyWith(color: theme.colorScheme.primary),
                              ),
                            ),
                            if (profileAsync.value != null) ...[
                              const SizedBox(width: 4),
                              UserTierBadge(
                                tier: profileAsync.value!.subscriptionTier,
                                size: 14,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatDate(rating.createdAt),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(width: 4),
                    _RatingMenuButton(rating: rating),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: List.generate(5, (i) {
                    return Icon(
                      i < rating.rating
                          ? CupertinoIcons.star_fill
                          : CupertinoIcons.star,
                      size: 12,
                      color: i < rating.rating
                          ? AppColors.star
                          : theme.colorScheme.outlineVariant,
                    );
                  }),
                ),
                if (rating.comment.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(rating.comment, style: AppTypography.subheadline),
                ],
                if (rating.notes != null && rating.notes!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.pencil_outline,
                              size: 12,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Notes',
                              style: AppTypography.footnoteEmphasized.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          rating.notes!,
                          style: AppTypography.footnote.copyWith(
                            fontStyle: FontStyle.italic,
                            color: theme.colorScheme.onSurface,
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
                            borderRadius: BorderRadius.circular(AppRadius.md),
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
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Cooked this ${rating.cookCountAtTime} ${rating.cookCountAtTime == 1 ? 'time' : 'times'}',
                      style: AppTypography.footnoteEmphasized.copyWith(
                        color: theme.colorScheme.secondary,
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
    final theme = Theme.of(context);
    final currentUser = ref.watch(authStateProvider).value;
    final isOwner = currentUser?.id == rating.userId;

    return PopupMenuButton<String>(
      icon: Icon(
        CupertinoIcons.ellipsis,
        size: 14,
        color: theme.colorScheme.onSurfaceVariant,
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
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(t.deleteRating),
              content: Text(t.deleteRatingConfirmation),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(t.cancel),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(
                    t.delete,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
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
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(t.userBlocked)));
          }
        }
      },
      itemBuilder: (context) {
        final t = AppLocalizations.of(context)!;
        return [
          if (isOwner) ...[
            PopupMenuItem(value: 'edit', child: Text(t.edit)),
            PopupMenuItem(
              value: 'delete',
              child: Text(
                t.delete,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
          ] else ...[
            PopupMenuItem(value: 'report', child: Text(t.reportContent)),
            PopupMenuItem(value: 'block', child: Text(t.blockUser)),
          ],
        ];
      },
    );
  }
}

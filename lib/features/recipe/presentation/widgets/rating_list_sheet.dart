import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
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
import '../../domain/entities/recipe_rating.dart';

class RatingListSheet extends ConsumerWidget {
  const RatingListSheet({super.key, required this.recipeId});
  final String recipeId;

  static void show(BuildContext context, String recipeId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (context) => RatingListSheet(recipeId: recipeId),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text('Ratings & Reviews', style: theme.textTheme.titleLarge),
          ),
          const Divider(),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('recipe_ratings')
                  .where('recipeId', isEqualTo: recipeId)
                  .orderBy('createdAt', descending: true)
                  .snapshots()
                  .handleError((error) {
                if (error is FirebaseException && error.code == 'failed-precondition') {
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
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
                      ),
                    ),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: AppleLoadingIndicator());
                }

                final ratings = snapshot.data?.docs
                        .map((doc) => RecipeRating.fromMap(doc.id, doc.data()))
                        .toList() ??
                    [];

                if (ratings.isEmpty) {
                  return Center(child: Text('No ratings yet.', style: theme.textTheme.bodyLarge));
                }

                // Item 8: Prioritize my ratings and followed user ratings
                final user = ref.read(authStateProvider).value;
                final following = ref.watch(followingProvider(user?.id ?? '')).value ?? [];
                final followingIds = following.map((f) => f.id).toSet();

                final sortedRatings = List<RecipeRating>.from(ratings);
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

                return ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  itemCount: sortedRatings.length,
                  itemBuilder: (context, index) {
                    final rating = sortedRatings[index];
                    return _RatingItem(rating: rating);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingItem extends StatelessWidget {
  const _RatingItem({required this.rating});
  final RecipeRating rating;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              Navigator.pop(context);
              context.push(RouteNames.userProfilePath(rating.userId));
            },
            child: UserAvatar(url: rating.avatarUrl, radius: 18),
          ),
          const SizedBox(width: AppSpacing.md),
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
                          context.push(RouteNames.userProfilePath(rating.userId));
                        },
                        child: Text(
                          '@${rating.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                            fontSize: 14,
                          ),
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
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: List.generate(5, (i) {
                    return Icon(
                      i < rating.rating ? CupertinoIcons.star_fill : CupertinoIcons.star,
                      size: 12,
                      color: i < rating.rating ? Colors.amber : theme.colorScheme.outlineVariant,
                    );
                  }),
                ),
                if (rating.comment.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    rating.comment,
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 14),
                  ),
                ],
                if (rating.notes != null && rating.notes!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(CupertinoIcons.pencil_outline, size: 12, color: theme.colorScheme.primary),
                            const SizedBox(width: 4),
                            Text(
                              'Notes',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          rating.notes!,
                          style: theme.textTheme.bodySmall?.copyWith(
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
                      scrollDirection: Axis.horizontal,
                      itemCount: rating.imageUrls.length,
                      itemBuilder: (context, i) {
                        return Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            child: Image.network(
                              rating.imageUrls[i],
                              width: 120,
                              height: 120,
                              fit: BoxFit.cover,
                            ),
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
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.secondary,
                        fontStyle: FontStyle.italic,
                        fontSize: 11,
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

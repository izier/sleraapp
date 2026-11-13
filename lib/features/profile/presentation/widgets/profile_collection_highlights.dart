import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../lists/domain/entities/slera_list.dart';
import '../../../lists/presentation/providers/lists_provider.dart';
import '../../../lists/presentation/widgets/create_list_dialog.dart';

/// Stream of public lists for any given user.
final userPublicCollectionsProvider =
    StreamProvider.family<List<SleraList>, String>((ref, userId) {
      if (userId.isEmpty) return Stream.value([]);

      return FirebaseFirestore.instance
          .collection('lists')
          .where('userId', isEqualTo: userId)
          .where('visibility', isEqualTo: 'public')
          .snapshots()
          .map((snap) {
            final list = snap.docs
                .map((doc) => SleraList.fromMap(doc.id, doc.data()))
                .toList();
            list.sort((a, b) {
              final aDate = a.updatedAt ?? a.createdAt ?? DateTime(2000);
              final bDate = b.updatedAt ?? b.createdAt ?? DateTime(2000);
              return bDate.compareTo(aDate);
            });
            return list;
          });
    });

/// Instagram-style horizontal Collection Highlights row on the Profile page.
class ProfileCollectionHighlights extends ConsumerWidget {
  const ProfileCollectionHighlights({
    super.key,
    required this.userId,
    required this.isSelf,
  });

  final String userId;
  final bool isSelf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final collectionsAsync = isSelf
        ? ref.watch(userListsProvider)
        : ref.watch(userPublicCollectionsProvider(userId));

    return collectionsAsync.when(
      loading: () => const SizedBox(height: 94),
      error: (_, _) => const SizedBox.shrink(),
      data: (collections) {
        if (!isSelf && collections.isEmpty) {
          return const SizedBox.shrink();
        }

        final itemCount = isSelf ? collections.length + 1 : collections.length;

        return SizedBox(
          height: 96,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
            ),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: itemCount,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
            itemBuilder: (context, index) {
              if (isSelf && index == 0) {
                return _buildNewHighlightBubble(context, t);
              }
              final collection = isSelf
                  ? collections[index - 1]
                  : collections[index];
              return _buildCollectionHighlightBubble(context, collection);
            },
          ),
        );
      },
    );
  }

  Widget _buildNewHighlightBubble(BuildContext context, AppLocalizations t) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => CreateListDialog.show(context),
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.5),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                CupertinoIcons.add,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              t.newCollection,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.caption2.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCollectionHighlightBubble(
    BuildContext context,
    SleraList collection,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasCover =
        collection.coverImageUrl != null &&
        collection.coverImageUrl!.isNotEmpty;

    return GestureDetector(
      onTap: () {
        context.push(RouteNames.listDetailPath(collection.id));
      },
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: isDark ? 0.3 : 0.6,
                      ),
                      width: 1.5,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2.5),
                    child: ClipOval(
                      child: hasCover
                          ? CachedNetworkImage(
                              imageUrl: collection.coverImageUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, _) => Container(
                                color: isDark
                                    ? AppColors.surfaceAltDark
                                    : AppColors.surfaceAlt,
                              ),
                              errorWidget: (_, _, _) => _fallbackCover(isDark),
                            )
                          : _fallbackCover(isDark),
                    ),
                  ),
                ),
                if (collection.visibility == 'private' && isSelf)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2.0),
                      decoration: const BoxDecoration(
                        color: AppColors.cardDark,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        CupertinoIcons.lock_fill,
                        size: 10,
                        color: AppColors.textOnDark,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              collection.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.caption2.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackCover(bool isDark) {
    return Container(
      color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
      alignment: Alignment.center,
      child: const Icon(
        CupertinoIcons.list_bullet,
        size: 20,
        color: AppColors.primary,
      ),
    );
  }
}

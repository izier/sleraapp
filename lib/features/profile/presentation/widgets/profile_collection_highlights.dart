import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../lists/domain/entities/slera_list.dart';
import '../../../lists/presentation/providers/lists_provider.dart';
import '../../../lists/presentation/widgets/create_list_dialog.dart';

/// Stream of public lists for any given user.
final userPublicCollectionsProvider =
    StreamProvider.autoDispose.family<List<SleraList>, String>((ref, userId) {
      if (userId.isEmpty) return Stream.value([]);

      return FirebaseFirestore.instance
          .collection('lists')
          .where('userId', isEqualTo: userId)
          .where('visibility', isEqualTo: 'public')
          .limit(50)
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
      loading: () => const SizedBox(height: 96),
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
    final ext = AppThemeExtension.of(context);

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
                color: ext.tonalBg,
                border: Border.all(
                  color: ext.tonalBorder,
                  width: 1.5,
                ),
              ),
              child: Center(
                child: AppIcon(
                  AppIcons.add,
                  color: ext.primaryText,
                  size: AppIconSize.nav,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              t.newCollection,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.caption2Emphasized.copyWith(
                color: ext.textPrimary,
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
    final ext = AppThemeExtension.of(context);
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
                    border: Border.all(color: ext.borderHairline, width: 1.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2.5),
                    child: ClipOval(
                      child: hasCover
                          ? CachedNetworkImage(
                              imageUrl: collection.coverImageUrl!,
                              fit: BoxFit.cover,
                              memCacheWidth: 160,
                              memCacheHeight: 160,
                              placeholder: (_, _) =>
                                  Container(color: ext.surfaceAltColor),
                              errorWidget: (_, _, _) => _fallbackCover(ext),
                            )
                          : _fallbackCover(ext),
                    ),
                  ),
                ),
                if (collection.visibility == 'private' && isSelf)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.xxs),
                      decoration: const BoxDecoration(
                        color: AppColors.overlayDark,
                        shape: BoxShape.circle,
                      ),
                      child: const AppIcon(
                        AppIcons.lock,
                        selected: true,
                        size: AppIconSize.micro,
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
              style: AppTypography.caption2Emphasized.copyWith(
                color: ext.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackCover(AppThemeExtension ext) {
    return Container(
      color: ext.surfaceAltColor,
      alignment: Alignment.center,
      child: AppIcon(
        AppIcons.list,
        size: AppIconSize.control,
        color: ext.primaryText,
      ),
    );
  }
}

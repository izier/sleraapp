import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../shared/widgets/layout/glass_container.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../domain/entities/collection_item.dart';
import '../providers/collections_provider.dart';
import 'create_collection_dialog.dart';

/// Modal bottom sheet allowing users to save a Recipe or Bite to any collection.
class SaveToCollectionSheet extends ConsumerWidget {
  const SaveToCollectionSheet({
    super.key,
    required this.itemType,
    required this.refId,
    required this.title,
    this.thumbnailUrl,
    this.authorName,
  });

  final CollectionItemType itemType;
  final String refId;
  final String title;
  final String? thumbnailUrl;
  final String? authorName;

  static Future<void> show(
    BuildContext context, {
    required CollectionItemType itemType,
    required String refId,
    required String title,
    String? thumbnailUrl,
    String? authorName,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SaveToCollectionSheet(
        itemType: itemType,
        refId: refId,
        title: title,
        thumbnailUrl: thumbnailUrl,
        authorName: authorName,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final collectionsAsync = ref.watch(userCollectionsProvider);

    return GlassContainer(
      borderRadius: AppRadius.sheetRadius,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Save to Collection',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(CupertinoIcons.xmark_circle_fill),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Create New Collection button
            OutlinedButton.icon(
              onPressed: () async {
                final initialItem = CollectionItem(
                  id: '',
                  type: itemType,
                  refId: refId,
                  title: title,
                  thumbnailUrl: thumbnailUrl,
                  authorName: authorName,
                  addedAt: DateTime.now(),
                );

                final createdId = await CreateCollectionDialog.show(
                  context,
                  initialItem: initialItem,
                );

                if (createdId != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Created collection and saved item!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  Navigator.of(context).pop();
                }
              },
              icon: const Icon(CupertinoIcons.plus_circle, size: 18),
              label: const Text('New Collection'),
              style: OutlinedButton.styleFrom(
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.buttonRadius,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Collections list
            Flexible(
              child: collectionsAsync.when(
                data: (collections) {
                  if (collections.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xl,
                      ),
                      child: Center(
                        child: Text(
                          'No collections yet. Create your first collection above!',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: collections.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: 56),
                    itemBuilder: (context, index) {
                      final collection = collections[index];
                      final isSaved = collection.items.any(
                        (i) =>
                            i.refId == refId &&
                            i.type == itemType,
                      );

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            image: collection.coverImageUrl != null
                                ? DecorationImage(
                                    image: NetworkImage(
                                      collection.coverImageUrl!,
                                    ),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: collection.coverImageUrl == null
                              ? Icon(
                                  collection.isCollaborative
                                      ? CupertinoIcons.person_2_fill
                                      : CupertinoIcons.folder_fill,
                                  color: theme.colorScheme.primary,
                                  size: 20,
                                )
                              : null,
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                collection.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (collection.isCollaborative) ...[
                              const SizedBox(width: AppSpacing.xs),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Shared',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color:
                                        theme.colorScheme.onPrimaryContainer,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '${collection.itemCount} items',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            isSaved
                                ? CupertinoIcons.bookmark_fill
                                : CupertinoIcons.bookmark,
                            color: isSaved
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          onPressed: () async {
                            final controller =
                                ref.read(collectionsControllerProvider);
                            if (isSaved) {
                              final item = collection.items.firstWhere(
                                (i) =>
                                    i.refId == refId &&
                                    i.type == itemType,
                              );
                              await controller.removeItemFromCollection(
                                collectionId: collection.id,
                                itemId: item.id,
                              );
                            } else {
                              await controller.addItemToCollection(
                                collectionId: collection.id,
                                type: itemType,
                                refId: refId,
                                title: title,
                                thumbnailUrl: thumbnailUrl,
                                authorName: authorName,
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Saved to "${collection.title}"',
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            }
                          },
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: AppleLoadingIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

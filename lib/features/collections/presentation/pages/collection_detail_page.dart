import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/glass_container.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/collection_item.dart';
import '../../domain/entities/slera_collection.dart';
import '../providers/collections_provider.dart';

class CollectionDetailPage extends ConsumerStatefulWidget {
  const CollectionDetailPage({
    super.key,
    required this.collectionId,
  });

  final String collectionId;

  @override
  ConsumerState<CollectionDetailPage> createState() =>
      _CollectionDetailPageState();
}

class _CollectionDetailPageState extends ConsumerState<CollectionDetailPage> {
  int _selectedFilterIndex = 0; // 0 = All, 1 = Recipes, 2 = Bites

  void _showCollaboratorsSheet(
    BuildContext context,
    SleraCollection collection,
    String currentUserId,
  ) {
    final theme = Theme.of(context);
    final user = ref.read(authStateProvider).value;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GlassContainer(
        borderRadius: AppRadius.sheetRadius,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Collaborators',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(CupertinoIcons.xmark_circle_fill),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'People who can add and remove recipes & bites in this collection.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Collaborator List
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: collection.collaboratorIds.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final uid = collection.collaboratorIds[index];
                  final collabData = collection.collaborators[uid] ?? {};
                  final name = collabData['name']?.toString() ??
                      (uid == collection.userId ? collection.ownerName : 'Collaborator');
                  final avatarUrl = collabData['avatarUrl']?.toString();
                  final isOwner = uid == collection.userId;
                  final isSelf = uid == currentUserId;

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 20,
                      backgroundColor:
                          theme.colorScheme.primaryContainer,
                      backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                          ? NetworkImage(avatarUrl)
                          : null,
                      child: avatarUrl == null || avatarUrl.isEmpty
                          ? Text(
                              name.isNotEmpty ? name[0].toUpperCase() : '?',
                              style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            isSelf ? '$name (You)' : name,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isOwner) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Owner',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    trailing: !isOwner && collection.isOwner(currentUserId)
                        ? IconButton(
                            icon: const Icon(
                              CupertinoIcons.minus_circle,
                              color: AppColors.error,
                              size: 20,
                            ),
                            onPressed: () async {
                              await ref
                                  .read(collectionsControllerProvider)
                                  .removeCollaborator(
                                    collectionId: collection.id,
                                    userId: uid,
                                  );
                            },
                          )
                        : null,
                  );
                },
              ),

              // Add from household if available
              if (user?.currentHouseholdId != null &&
                  user!.currentHouseholdId!.isNotEmpty &&
                  collection.isOwner(currentUserId)) ...[
                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Add from Household',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  future: FirebaseFirestore.instance
                      .collection('households')
                      .doc(user.currentHouseholdId)
                      .get(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || snapshot.data?.data() == null) {
                      return const SizedBox.shrink();
                    }
                    final data = snapshot.data!.data()!;
                    final memberIds =
                        List<String>.from(data['memberIds'] ?? []);

                    return Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final memberId in memberIds)
                          if (!collection.collaboratorIds.contains(memberId))
                            ActionChip(
                              avatar: const Icon(CupertinoIcons.person_badge_plus, size: 14),
                              label: Text('+ User $memberId'),
                              onPressed: () async {
                                await ref
                                    .read(collectionsControllerProvider)
                                    .addCollaborator(
                                      collectionId: collection.id,
                                      userId: memberId,
                                      name: 'Member',
                                    );
                              },
                            ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showEditSheet(BuildContext context, SleraCollection collection) {
    final titleCtrl = TextEditingController(text: collection.title);
    final descCtrl = TextEditingController(text: collection.description ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;

        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: GlassContainer(
            borderRadius: AppRadius.sheetRadius,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Edit Collection',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(CupertinoIcons.xmark_circle_fill),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: titleCtrl,
                    labelText: 'Collection Name',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: descCtrl,
                    labelText: 'Description',
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: () async {
                      if (titleCtrl.text.trim().isEmpty) return;
                      await ref
                          .read(collectionsControllerProvider)
                          .updateCollectionDetails(
                            collectionId: collection.id,
                            title: titleCtrl.text,
                            description: descCtrl.text,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: const Text('Save Changes'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final collectionAsync =
        ref.watch(collectionDetailProvider(widget.collectionId));
    final currentUser = ref.watch(authStateProvider).value;
    final currentUserId = currentUser?.id ?? '';

    return Scaffold(
      body: collectionAsync.when(
        data: (collection) {
          if (collection == null) {
            return Scaffold(
              appBar: AppBar(),
              body: const AppEmptyState(
                icon: CupertinoIcons.folder_badge_minus,
                title: 'Collection Not Found',
                message: 'This collection may have been deleted.',
              ),
            );
          }

          final filteredItems = collection.items.where((item) {
            if (_selectedFilterIndex == 1) {
              return item.type == CollectionItemType.recipe;
            } else if (_selectedFilterIndex == 2) {
              return item.type == CollectionItemType.bite;
            }
            return true;
          }).toList();

          final isOwner = collection.isOwner(currentUserId);
          final isCollaborator = collection.isCollaborator(currentUserId);

          return CustomScrollView(
            slivers: [
              // Hero AppBar
              SliverAppBar.large(
                title: Text(collection.title),
                actions: [
                  if (collection.isCollaborative)
                    IconButton(
                      icon: const Icon(CupertinoIcons.person_2),
                      tooltip: 'Collaborators',
                      onPressed: () => _showCollaboratorsSheet(
                        context,
                        collection,
                        currentUserId,
                      ),
                    ),
                  PopupMenuButton<String>(
                    icon: const Icon(CupertinoIcons.ellipsis_vertical),
                    onSelected: (val) async {
                      if (val == 'edit') {
                        _showEditSheet(context, collection);
                      } else if (val == 'collaborators') {
                        _showCollaboratorsSheet(
                          context,
                          collection,
                          currentUserId,
                        );
                      } else if (val == 'delete') {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete Collection?'),
                            content: Text(
                              'Are you sure you want to delete "${collection.title}"? This cannot be undone.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.error,
                                ),
                                onPressed: () => Navigator.of(ctx).pop(true),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );

                        if (confirmed == true && context.mounted) {
                          await ref
                              .read(collectionsControllerProvider)
                              .deleteCollection(collection.id);
                          if (context.mounted) {
                            context.pop();
                          }
                        }
                      }
                    },
                    itemBuilder: (ctx) => [
                      if (isOwner || isCollaborator)
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(CupertinoIcons.pencil, size: 18),
                              SizedBox(width: 8),
                              Text('Edit Details'),
                            ],
                          ),
                        ),
                      if (collection.isCollaborative)
                        const PopupMenuItem(
                          value: 'collaborators',
                          child: Row(
                            children: [
                              Icon(CupertinoIcons.person_2, size: 18),
                              SizedBox(width: 8),
                              Text('Manage Collaborators'),
                            ],
                          ),
                        ),
                      if (isOwner)
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(CupertinoIcons.trash,
                                  size: 18, color: AppColors.error),
                              SizedBox(width: 8),
                              Text(
                                'Delete Collection',
                                style: TextStyle(color: AppColors.error),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),

              // Header Metadata
              SliverToBoxAdapter(
                child: AdaptiveContentWidth(
                  padding: EdgeInsets.symmetric(
                    horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Description
                      if (collection.description != null &&
                          collection.description!.isNotEmpty) ...[
                        Text(
                          collection.description!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],

                      // Collaborators row & badge
                      Row(
                        children: [
                          if (collection.isCollaborative) ...[
                            InkWell(
                              onTap: () => _showCollaboratorsSheet(
                                context,
                                collection,
                                currentUserId,
                              ),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    // Avatar pile
                                    SizedBox(
                                      height: 28,
                                      width: (collection.collaboratorIds.length
                                                  .clamp(1, 4) *
                                              18.0) +
                                          12,
                                      child: Stack(
                                        children: [
                                          for (var i = 0;
                                              i <
                                                  collection
                                                      .collaboratorIds.length
                                                      .clamp(0, 4);
                                              i++) ...[
                                            Positioned(
                                              left: i * 18.0,
                                              child: CircleAvatar(
                                                radius: 13,
                                                backgroundColor: theme
                                                    .colorScheme.surface,
                                                child: CircleAvatar(
                                                  radius: 12,
                                                  backgroundColor: theme
                                                      .colorScheme
                                                      .primaryContainer,
                                                  child: Text(
                                                    '${i + 1}',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      color: theme
                                                          .colorScheme
                                                          .onPrimaryContainer,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text(
                                      '${collection.collaboratorIds.length} collaborators',
                                      style:
                                          theme.textTheme.labelMedium?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Icon(
                                      CupertinoIcons.chevron_right,
                                      size: 14,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ] else ...[
                            Icon(
                              CupertinoIcons.lock_fill,
                              size: 14,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Private Collection',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const Spacer(),
                          Text(
                            '${collection.itemCount} items',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppSpacing.md),

                      // Segmented Filter
                      CupertinoSlidingSegmentedControl<int>(
                        groupValue: _selectedFilterIndex,
                        children: {
                          0: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Text('All (${collection.items.length})'),
                          ),
                          1: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Text('Recipes (${collection.recipeCount})'),
                          ),
                          2: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Text('Bites (${collection.biteCount})'),
                          ),
                        },
                        onValueChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedFilterIndex = val);
                          }
                        },
                      ),

                      const SizedBox(height: AppSpacing.md),
                    ],
                  ),
                ),
              ),

              // Items Grid / List
              if (filteredItems.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: AppEmptyState(
                    icon: CupertinoIcons.tray,
                    title: 'No items in this filter',
                    message:
                        'Add recipes or video bites to this collection to see them here.',
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                    0,
                    SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                    AppSpacing.xl,
                  ),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 240,
                      mainAxisSpacing: AppSpacing.md,
                      crossAxisSpacing: AppSpacing.md,
                      childAspectRatio: 0.72,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final item = filteredItems[index];
                        return _CollectionItemCard(
                          item: item,
                          isCollaborative: collection.isCollaborative,
                          onRemove: isOwner || isCollaborator
                              ? () async {
                                  await ref
                                      .read(collectionsControllerProvider)
                                      .removeItemFromCollection(
                                        collectionId: collection.id,
                                        itemId: item.id,
                                      );
                                }
                              : null,
                        );
                      },
                      childCount: filteredItems.length,
                    ),
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(child: AppleLoadingIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _CollectionItemCard extends ConsumerWidget {
  const _CollectionItemCard({
    required this.item,
    required this.isCollaborative,
    this.onRemove,
  });

  final CollectionItem item;
  final bool isCollaborative;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isBite = item.type == CollectionItemType.bite;

    return GlassContainer(
      borderRadius: AppRadius.cardRadius,
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppRadius.cardRadius,
        onTap: () {
          if (isBite) {
            context.push(RouteNames.videoFeed);
          } else {
            context.push(RouteNames.recipeDetailPath(item.refId));
          }
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: item.thumbnailUrl != null &&
                            item.thumbnailUrl!.isNotEmpty
                        ? Image.network(
                            item.thumbnailUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color:
                                  theme.colorScheme.surfaceContainerHighest,
                              child: Icon(
                                isBite
                                    ? CupertinoIcons.play_rectangle
                                    : CupertinoIcons.book,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          )
                        : Container(
                            color: theme.colorScheme.surfaceContainerHighest,
                            child: Icon(
                              isBite
                                  ? CupertinoIcons.play_rectangle
                                  : CupertinoIcons.book,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                  ),

                  // Type badge (Recipe / Bite)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isBite
                                ? CupertinoIcons.play_fill
                                : CupertinoIcons.book_fill,
                            size: 10,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isBite ? 'Bite' : 'Recipe',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Remove button
                  if (onRemove != null)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: IconButton(
                        icon: const Icon(
                          CupertinoIcons.xmark_circle_fill,
                          color: Colors.white70,
                          size: 20,
                        ),
                        onPressed: onRemove,
                      ),
                    ),
                ],
              ),
            ),

            // Details
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (item.authorName != null &&
                      item.authorName!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'by ${item.authorName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                  if (isCollaborative &&
                      item.addedByName != null &&
                      item.addedByName!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          CupertinoIcons.person_crop_circle,
                          size: 11,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            'Added by ${item.addedByName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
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

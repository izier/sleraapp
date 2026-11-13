import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/slera_list_item.dart';
import '../../domain/entities/slera_list.dart';
import '../providers/lists_provider.dart';

class ListDetailPage extends ConsumerStatefulWidget {
  const ListDetailPage({
    super.key,
    required this.listId,
  });

  final String listId;

  @override
  ConsumerState<ListDetailPage> createState() => _ListDetailPageState();
}

class _ListDetailPageState extends ConsumerState<ListDetailPage> {
  int _selectedFilterIndex = 0; // 0 = All, 1 = Recipes, 2 = Bites

  void _showCollaboratorsSheet(
    BuildContext context,
    SleraList list,
    String currentUserId,
  ) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final user = ref.read(authStateProvider).value;

    AppBottomSheet.show(
      context: context,
      title: t.collaboratorsTitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.listCollaboratorsDescription,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Collaborator List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: list.collaboratorIds.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final uid = list.collaboratorIds[index];
              final collabData = list.collaborators[uid] ?? {};
              final name = collabData['name']?.toString() ??
                  (uid == list.userId ? list.ownerName : 'Collaborator');
              final avatarUrl = collabData['avatarUrl']?.toString();
              final isOwner = uid == list.userId;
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
                          t.owner,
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
                trailing: !isOwner && list.isOwner(currentUserId)
                    ? IconButton(
                        icon: const Icon(
                          CupertinoIcons.minus_circle,
                          color: AppColors.error,
                          size: 20,
                        ),
                        onPressed: () async {
                          await ref
                              .read(listsControllerProvider)
                              .removeCollaborator(
                                listId: list.id,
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
              list.isOwner(currentUserId)) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            Text(
              t.addFromHousehold,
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
                      if (!list.collaboratorIds.contains(memberId))
                        ActionChip(
                          avatar: const Icon(CupertinoIcons.person_badge_plus, size: 14),
                          label: Text('+ User $memberId'),
                          onPressed: () async {
                            await ref
                                .read(listsControllerProvider)
                                .addCollaborator(
                                  listId: list.id,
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
    );
  }

  void _showEditSheet(BuildContext context, SleraList list) {
    final titleCtrl = TextEditingController(text: list.title);
    final descCtrl = TextEditingController(text: list.description ?? '');
    final t = AppLocalizations.of(context)!;

    AppBottomSheet.show(
      context: context,
      title: t.editDetailsAction,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: titleCtrl,
            labelText: t.collectionNameLabel,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: descCtrl,
            labelText: t.collectionDescriptionLabel,
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              await ref
                  .read(listsControllerProvider)
                  .updateListDetails(
                    listId: list.id,
                    title: titleCtrl.text,
                    description: descCtrl.text,
                  );
              if (context.mounted) Navigator.of(context).pop();
            },
            child: Text(t.collectionSaveLabel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final listAsync = ref.watch(listDetailProvider(widget.listId));
    final currentUser = ref.watch(authStateProvider).value;
    final currentUserId = currentUser?.id ?? '';

    return Scaffold(
      body: listAsync.when(
        data: (list) {
          if (list == null) {
            return Scaffold(
              appBar: AppBar(),
              body: AppEmptyState(
                icon: CupertinoIcons.folder_badge_minus,
                title: t.collectionNotFoundTitle,
                message: 'This list may have been deleted.',
              ),
            );
          }

          final filteredItems = list.items.where((item) {
            if (_selectedFilterIndex == 1) {
              return item.type == SleraListItemType.recipe;
            } else if (_selectedFilterIndex == 2) {
              return item.type == SleraListItemType.bite;
            }
            return true;
          }).toList();

          final isOwner = list.isOwner(currentUserId);
          final isCollaborator = list.isCollaborator(currentUserId);

          return CustomScrollView(
            slivers: [
              // Hero AppBar
              SliverAppBar.large(
                title: Text(list.title),
                actions: [
                  if (list.isCollaborative)
                    IconButton(
                      icon: const Icon(CupertinoIcons.person_2),
                      tooltip: t.collaboratorsTitle,
                      onPressed: () => _showCollaboratorsSheet(
                        context,
                        list,
                        currentUserId,
                      ),
                    ),
                  PopupMenuButton<String>(
                    icon: const Icon(CupertinoIcons.ellipsis_vertical),
                    onSelected: (val) async {
                      if (val == 'edit') {
                        _showEditSheet(context, list);
                      } else if (val == 'collaborators') {
                        _showCollaboratorsSheet(
                          context,
                          list,
                          currentUserId,
                        );
                      } else if (val == 'delete') {
                        final confirmed = await AdaptiveDialog.showConfirmation(
                          context: context,
                          title: t.deleteCollectionPrompt,
                          message:
                              'Are you sure you want to delete "${list.title}"? This cannot be undone.',
                          confirmText: t.delete,
                          isDestructive: true,
                        );

                        if (confirmed == true && context.mounted) {
                          await ref
                              .read(listsControllerProvider)
                              .deleteList(list.id);
                          if (context.mounted) {
                            context.pop();
                          }
                        }
                      }
                    },
                    itemBuilder: (ctx) => [
                      if (isOwner || isCollaborator)
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              const Icon(CupertinoIcons.pencil, size: 18),
                              const SizedBox(width: 8),
                              Text(t.editDetailsAction),
                            ],
                          ),
                        ),
                      if (list.isCollaborative)
                        PopupMenuItem(
                          value: 'collaborators',
                          child: Row(
                            children: [
                              const Icon(CupertinoIcons.person_2, size: 18),
                              const SizedBox(width: 8),
                              Text(t.manageCollaboratorsAction),
                            ],
                          ),
                        ),
                      if (isOwner)
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              const Icon(CupertinoIcons.trash,
                                  size: 18, color: AppColors.error),
                              const SizedBox(width: 8),
                              Text(
                                t.delete,
                                style: const TextStyle(color: AppColors.error),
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
                      if (list.description != null &&
                          list.description!.isNotEmpty) ...[
                        Text(
                          list.description!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],

                      // Collaborators row & badge
                      Row(
                        children: [
                          if (list.isCollaborative) ...[
                            InkWell(
                              onTap: () => _showCollaboratorsSheet(
                                context,
                                list,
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
                                      width: (list.collaboratorIds.length
                                                  .clamp(1, 4) *
                                              18.0) +
                                          12,
                                      child: Stack(
                                        children: [
                                          for (var i = 0;
                                              i <
                                                  list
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
                                      '${list.collaboratorIds.length} collaborators',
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
                              t.privateList,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const Spacer(),
                          Text(
                            t.chatItemsCount(list.itemCount),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppSpacing.md),

                      // Segmented Filter using canonical SleraTabBar
                      SleraTabBar<int>(
                        selectedValue: _selectedFilterIndex,
                        onChanged: (val) {
                          setState(() => _selectedFilterIndex = val);
                        },
                        items: [
                          SleraTabItem(
                            value: 0,
                            label: t.all,
                            badge: '${list.items.length}',
                          ),
                          SleraTabItem(
                            value: 1,
                            label: t.recipes,
                            badge: '${list.recipeCount}',
                          ),
                          SleraTabItem(
                            value: 2,
                            label: t.bites,
                            badge: '${list.biteCount}',
                          ),
                        ],
                      ),

                      const SizedBox(height: AppSpacing.md),
                    ],
                  ),
                ),
              ),

              // Items Grid / List
              if (filteredItems.isEmpty)
                AppEmptyState.empty(
                  useSliver: true,
                  icon: list.items.isEmpty
                      ? CupertinoIcons.tray
                      : CupertinoIcons.slider_horizontal_3,
                  title: list.items.isEmpty
                      ? t.collectionNotFoundTitle
                      : t.noItemsInFilter,
                  message: list.items.isEmpty
                      ? 'Add recipes or video bites to this list to see them here.'
                      : t.noSearchResultsHint,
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
                        return _ListItemCard(
                          item: item,
                          isCollaborative: list.isCollaborative,
                          onRemove: isOwner || isCollaborator
                              ? () async {
                                  await ref
                                      .read(listsControllerProvider)
                                      .removeItemFromList(
                                        listId: list.id,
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
        error: (e, _) => Center(child: Text(t.errorWithDetails(e.toString()))),
      ),
    );
  }
}

class _ListItemCard extends ConsumerWidget {
  const _ListItemCard({
    required this.item,
    required this.isCollaborative,
    this.onRemove,
  });

  final SleraListItem item;
  final bool isCollaborative;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final isBite = item.type == SleraListItemType.bite;

    return SleraCard.elevated(
      borderRadius: AppRadius.card,
      padding: EdgeInsets.zero,
      onTap: () {
        if (isBite) {
          context.push(
            RouteNames.videoFeed,
            extra: {'biteId': item.refId},
          );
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
                      decoration: const BoxDecoration(
                        color: AppColors.overlayMid,
                        borderRadius: BorderRadius.all(Radius.circular(4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isBite
                                ? CupertinoIcons.play_fill
                                : CupertinoIcons.book_fill,
                            size: 10,
                            color: AppColors.textOnDark,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isBite ? 'Bite' : 'Recipe',
                            style: const TextStyle(
                              color: AppColors.textOnDark,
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
                          color: AppColors.textSecondaryDark,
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
                      t.byAuthor(item.authorName!),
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
                            t.addedByAuthor(item.addedByName!),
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
    );
  }
}

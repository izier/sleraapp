import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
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
                          style: AppTypography.subheadlineEmphasized.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        )
                      : null,
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        isSelf ? '$name (You)' : name,
                        style: AppTypography.subheadlineEmphasized,
                      ),
                    ),
                    if (isOwner) ...[
                      const SizedBox(width: AppSpacing.xs),
                      SleraBadge(
                        label: t.owner,
                        tone: SleraBadgeTone.primary,
                        compact: true,
                      ),
                    ],
                  ],
                ),
                trailing: !isOwner && list.isOwner(currentUserId)
                    ? SleraIconButton.ghost(
                        appIcon: AppIcons.removeCircle,
                        iconColor: AppColors.error,
                        size: SleraIconButtonSize.small,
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
                          avatar: const AppIcon(
                            AppIcons.personAdd,
                            size: AppIconSize.inline - 2,
                          ),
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
          SleraButton.filled(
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
            label: t.collectionSaveLabel,
            width: double.infinity,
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
              body: AppEmptyState.empty(
                iconPair: AppIcons.list,
                title: t.collectionNotFoundTitle,
                message: 'This list may have been deleted.',
              ),
            );
          }

          final showBites = ref.watch(
            isFeatureGloballyEnabledProvider(AppFeature.bitesVideoFeed),
          );
          final activeFilterIndex =
              (!showBites && _selectedFilterIndex == 2) ? 0 : _selectedFilterIndex;

          final filteredItems = list.items.where((item) {
            if (!showBites && item.type == SleraListItemType.bite) {
              return false;
            }
            if (activeFilterIndex == 1) {
              return item.type == SleraListItemType.recipe;
            } else if (activeFilterIndex == 2) {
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
                    SleraIconButton.ghost(
                      appIcon: AppIcons.people,
                      tooltip: t.collaboratorsTitle,
                      onPressed: () => _showCollaboratorsSheet(
                        context,
                        list,
                        currentUserId,
                      ),
                    ),
                  PopupMenuButton<String>(
                    icon: const AppIcon(AppIcons.ellipsisVertical),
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
                              const AppIcon(AppIcons.edit, size: AppIconSize.inline),
                              const SizedBox(width: AppSpacing.sm),
                              Text(t.editDetailsAction),
                            ],
                          ),
                        ),
                      if (list.isCollaborative)
                        PopupMenuItem(
                          value: 'collaborators',
                          child: Row(
                            children: [
                              const AppIcon(AppIcons.people, size: AppIconSize.inline),
                              const SizedBox(width: AppSpacing.sm),
                              Text(t.manageCollaboratorsAction),
                            ],
                          ),
                        ),
                      if (isOwner)
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              const AppIcon(
                                AppIcons.delete,
                                size: AppIconSize.inline,
                                color: AppColors.error,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                t.delete,
                                style: AppTypography.body.copyWith(
                                  color: AppColors.error,
                                ),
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
                                                    style: AppTypography
                                                        .caption2Emphasized
                                                        .copyWith(
                                                      color: theme.colorScheme
                                                          .onPrimaryContainer,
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
                                    const AppIcon(
                                      AppIcons.forward,
                                      size: AppIconSize.inline - 2,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ] else ...[
                            AppIcon(
                              AppIcons.lock,
                              selected: true,
                              size: AppIconSize.inline - 2,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: AppSpacing.xs),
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
                        selectedValue: activeFilterIndex,
                        onChanged: (val) {
                          setState(() => _selectedFilterIndex = val);
                        },
                        items: [
                          SleraTabItem(
                            value: 0,
                            label: t.all,
                            badge: '${showBites ? list.items.length : list.recipeCount}',
                          ),
                          SleraTabItem(
                            value: 1,
                            label: t.recipes,
                            badge: '${list.recipeCount}',
                          ),
                          if (showBites)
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
                  iconPair: list.items.isEmpty
                      ? AppIcons.list
                      : AppIcons.filter,
                  title: list.items.isEmpty
                      ? t.emptyListTitle
                      : t.noItemsInFilter,
                  message: list.items.isEmpty
                      ? t.emptyListSubtitle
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
                      top: Radius.circular(AppRadius.card),
                    ),
                    child: item.thumbnailUrl != null &&
                            item.thumbnailUrl!.isNotEmpty
                        ? RecipeImage(
                            url: item.thumbnailUrl,
                            fit: BoxFit.cover,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(AppRadius.card),
                            ),
                          )
                        : Container(
                            color: theme.colorScheme.surfaceContainerHighest,
                            child: AppIcon(
                              isBite ? AppIcons.video : AppIcons.recipes,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                  ),

                  // Type badge (Recipe / Bite)
                  Positioned(
                    top: AppSpacing.sm,
                    left: AppSpacing.sm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs + 2,
                        vertical: AppSpacing.xxs + 1,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.overlayMid,
                        borderRadius: AppRadius.xsRadius,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIcon(
                            isBite ? AppIcons.play : AppIcons.recipes,
                            selected: true,
                            size: AppIconSize.inline - 4,
                            color: AppColors.textOnDark,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            isBite ? 'Bite' : 'Recipe',
                            style: AppTypography.caption2Emphasized.copyWith(
                              color: AppColors.textOnDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Remove button
                  if (onRemove != null)
                    Positioned(
                      top: AppSpacing.xs,
                      right: AppSpacing.xs,
                      child: SleraIconButton.ghost(
                        appIcon: AppIcons.close,
                        iconColor: AppColors.textSecondaryDark,
                        size: SleraIconButtonSize.small,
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
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        AppIcon(
                          AppIcons.profile,
                          size: AppIconSize.inline - 4,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: AppSpacing.xxs + 1),
                        Flexible(
                          child: Text(
                            t.addedByAuthor(item.addedByName!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption2Emphasized.copyWith(
                              color: theme.colorScheme.primary,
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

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
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/app_dropdown.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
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
    final ext = AppThemeExtension.of(context);
    final user = ref.read(authStateProvider).value;
    final householdId = user?.currentHouseholdId;
    final householdFuture =
        (householdId != null &&
            householdId.isNotEmpty &&
            list.isOwner(currentUserId))
        ? FirebaseFirestore.instance
              .collection('households')
              .doc(householdId)
              .get()
        : null;

    AppBottomSheet.show(
      context: context,
      title: t.collaboratorsTitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.listCollaboratorsDescription,
            style: AppTypography.footnote.copyWith(color: ext.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),

          // Collaborator List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: list.collaboratorIds.length,
            separatorBuilder: (_, _) =>
                Divider(height: 0.5, thickness: 0.5, color: ext.dividerColor),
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
                leading: UserAvatar(
                  url: avatarUrl,
                  radius: 20,
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        isSelf ? '$name (You)' : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: ext.textPrimary,
                        ),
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
                        iconColor: ext.errorText,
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
          if (householdFuture != null) ...[
            const SizedBox(height: AppSpacing.md),
            Divider(height: 0.5, thickness: 0.5, color: ext.dividerColor),
            const SizedBox(height: AppSpacing.sm),
            Text(
              t.addFromHousehold,
              style: AppTypography.subheadlineEmphasized.copyWith(
                color: ext.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              future: householdFuture,
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data?.data() == null) {
                  return const SizedBox.shrink();
                }
                final data = snapshot.data!.data()!;
                final memberIds = List<String>.from(data['memberIds'] ?? []);

                return Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final memberId in memberIds)
                      if (!list.collaboratorIds.contains(memberId))
                        SleraFilterChip(
                          appIcon: AppIcons.personAdd,
                          label: '+ User $memberId',
                          selected: false,
                          onSelected: () async {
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

  void _showEditSheet(
    BuildContext context,
    SleraList list, {
    required bool isOwner,
  }) {
    final t = AppLocalizations.of(context)!;
    AppBottomSheet.show(
      context: context,
      title: t.editDetailsAction,
      child: _EditListDetailsSheet(list: list, isOwner: isOwner),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final listAsync = ref.watch(listDetailProvider(widget.listId));
    final currentUserId = ref.watch(currentUserIdProvider) ?? '';

    return Scaffold(
      body: listAsync.when(
        data: (list) {
          if (list == null) {
            return CustomScrollView(
              slivers: [
                SliverAppBar.large(
                  leading: const SleraBackButton(),
                  leadingWidth: SleraBackButton.appBarLeadingWidth,
                  backgroundColor: ext.bgColor,
                  surfaceTintColor: AppColors.transparent,
                  scrolledUnderElevation: 0,
                ),
                AppEmptyState.empty(
                  useSliver: true,
                  iconPair: AppIcons.list,
                  title: t.collectionNotFoundTitle,
                  message: 'This list may have been deleted.',
                ),
              ],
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
                leading: const SleraBackButton(),
                leadingWidth: SleraBackButton.appBarLeadingWidth,
                backgroundColor: ext.bgColor,
                surfaceTintColor: AppColors.transparent,
                scrolledUnderElevation: 0,
                title: Text(list.title),
                actions: [
                  if (list.isCollaborative) ...[
                    SleraIconButton.tonal(
                      appIcon: AppIcons.people,
                      tooltip: t.collaboratorsTitle,
                      onPressed: () => _showCollaboratorsSheet(
                        context,
                        list,
                        currentUserId,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  SleraIconButton.tonal(
                    appIcon: AppIcons.more,
                    tooltip: t.menu,
                    onPressed: () => AppBottomSheet.showActionMenu(
                      context: context,
                      items: [
                        if (isOwner || isCollaborator)
                          SleraActionSheetItem(
                            title: t.editDetailsAction,
                            appIcon: AppIcons.edit,
                            onTap: () =>
                                _showEditSheet(context, list, isOwner: isOwner),
                          ),
                        if (list.isCollaborative)
                          SleraActionSheetItem(
                            title: t.manageCollaboratorsAction,
                            appIcon: AppIcons.people,
                            onTap: () => _showCollaboratorsSheet(
                              context,
                              list,
                              currentUserId,
                            ),
                          ),
                        if (isOwner)
                          SleraActionSheetItem(
                            title: t.delete,
                            appIcon: AppIcons.delete,
                            destructive: true,
                            onTap: () async {
                              final confirmed =
                                  await AdaptiveDialog.showConfirmation(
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
                            },
                          ),
                      ],
                    ),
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
                          style: AppTypography.subheadline.copyWith(
                            color: ext.textSecondary,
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
                              borderRadius: AppRadius.smRadius,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.xs,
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
                                                backgroundColor: ext.bgColor,
                                                child: CircleAvatar(
                                                  radius: 12,
                                                  backgroundColor: ext.tonalBg,
                                                  child: Text(
                                                    '${i + 1}',
                                                    style: AppTypography
                                                        .caption2Emphasized
                                                        .copyWith(
                                                      color: ext.primaryText,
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
                                      style: AppTypography.footnoteEmphasized
                                          .copyWith(color: ext.primaryText),
                                    ),
                                    AppIcon(
                                      AppIcons.forward,
                                      size: AppIconSize.xs,
                                      color: ext.primaryText,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ] else ...[
                            AppIcon(
                              list.visibility == 'public'
                                  ? AppIcons.globe
                                  : (list.visibility == 'shared'
                                        ? AppIcons.people
                                        : AppIcons.lock),
                              selected: true,
                              size: AppIconSize.xs,
                              color: ext.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              list.visibility == 'public'
                                  ? t.publicList
                                  : (list.visibility == 'shared'
                                        ? t.visibilityShared
                                        : t.privateList),
                              style: AppTypography.caption1.copyWith(
                                color: ext.textSecondary,
                              ),
                            ),
                          ],
                          if (list.isCollaborative &&
                              list.visibility == 'public') ...[
                            const SizedBox(width: AppSpacing.sm),
                            SleraBadge(
                              label: t.visibilityPublic,
                              icon: AppIcons.globe,
                              tone: SleraBadgeTone.primary,
                              compact: true,
                            ),
                          ],
                          const Spacer(),
                          Text(
                            t.chatItemsCount(list.itemCount),
                            style: AppTypography.footnote.copyWith(
                              color: ext.textSecondary,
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
                                  try {
                                    await ref
                                        .read(listsControllerProvider)
                                        .removeItemFromList(
                                          listId: list.id,
                                          itemId: item.id,
                                        );
                                  } catch (_) {
                                    if (context.mounted) {
                                      SleraToast.error(
                                        context,
                                        t.errorSomethingWentWrong,
                                      );
                                    }
                                  }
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
        error: (e, _) => CustomScrollView(
          slivers: [
            SliverAppBar.large(
              leading: const SleraBackButton(),
              leadingWidth: SleraBackButton.appBarLeadingWidth,
              backgroundColor: ext.bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
            ),
            AppEmptyState.error(
              useSliver: true,
              title: t.errorSomethingWentWrong,
              message: t.errorWithDetails(e.toString()),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditListDetailsSheet extends ConsumerStatefulWidget {
  const _EditListDetailsSheet({
    required this.list,
    required this.isOwner,
  });

  final SleraList list;
  final bool isOwner;

  @override
  ConsumerState<_EditListDetailsSheet> createState() =>
      _EditListDetailsSheetState();
}

class _EditListDetailsSheetState extends ConsumerState<_EditListDetailsSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late String _visibility;
  bool _isSaving = false;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.list.title);
    _descCtrl = TextEditingController(text: widget.list.description ?? '');
    final rawVis = widget.list.visibility;
    _visibility = (rawVis == 'public' || rawVis == 'shared' || rawVis == 'private')
        ? rawVis
        : 'private';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = AppLocalizations.of(context)!.collectionNameHint);
      return;
    }
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await ref.read(listsControllerProvider).updateListDetails(
        listId: widget.list.id,
        title: title,
        description: _descCtrl.text.trim(),
        visibility: widget.isOwner ? _visibility : null,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        SleraToast.error(
          context,
          AppLocalizations.of(context)!.errorSomethingWentWrong,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: _titleCtrl,
          labelText: t.collectionNameLabel,
          errorText: _titleError,
          onChanged: (_) {
            if (_titleError != null) setState(() => _titleError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _descCtrl,
          labelText: t.collectionDescriptionLabel,
          maxLines: 2,
        ),
        if (widget.isOwner) ...[
          const SizedBox(height: AppSpacing.md),
          AppDropdown<String>(
            key: ValueKey(_visibility),
            value: _visibility,
            labelText: t.visibilityLabel,
            items: [
              DropdownMenuItem(
                value: 'private',
                child: Text(t.visibilityPrivate),
              ),
              DropdownMenuItem(
                value: 'shared',
                child: Text(t.visibilityShared),
              ),
              DropdownMenuItem(
                value: 'public',
                child: Text(t.visibilityPublic),
              ),
            ],
            onChanged: _isSaving
                ? null
                : (val) {
                    if (val != null) setState(() => _visibility = val);
                  },
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        SleraButton.filled(
          onPressed: _isSaving ? null : _save,
          isLoading: _isSaving,
          label: t.collectionSaveLabel,
          width: double.infinity,
        ),
      ],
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
    final ext = AppThemeExtension.of(context);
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
                if (item.thumbnailUrl != null &&
                    item.thumbnailUrl!.trim().isNotEmpty)
                  RecipeImage(
                    url: item.thumbnailUrl,
                    fit: BoxFit.cover,
                    borderRadius: BorderRadius.zero,
                  )
                else
                  Container(
                    color: ext.surfaceAltColor,
                    child: Center(
                      child: AppIcon(
                        isBite ? AppIcons.video : AppIcons.recipes,
                        size: AppIconSize.hero,
                        color: ext.textSecondary,
                      ),
                    ),
                  ),

                // Type badge (Recipe / Bite)
                Positioned(
                  top: AppSpacing.sm,
                  left: AppSpacing.sm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs6,
                      vertical: AppSpacing.xxs,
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
                          size: AppIconSize.micro,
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

                // Remove button with dark scrim for legibility on any photo
                if (onRemove != null)
                  Positioned(
                    top: AppSpacing.xs,
                    right: AppSpacing.xs,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        color: AppColors.overlayMid,
                        shape: BoxShape.circle,
                      ),
                      child: SleraIconButton.ghost(
                        appIcon: AppIcons.close,
                        iconColor: AppColors.textOnDark,
                        size: SleraIconButtonSize.small,
                        onPressed: onRemove,
                      ),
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
                  style: AppTypography.footnoteEmphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
                if (item.authorName != null &&
                    item.authorName!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    t.byAuthor(item.authorName!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption2.copyWith(
                      color: ext.textSecondary,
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
                        size: AppIconSize.micro,
                        color: ext.primaryText,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          t.addedByAuthor(item.addedByName!),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption2Emphasized.copyWith(
                            color: ext.primaryText,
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

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../domain/entities/slera_list.dart';
import '../../domain/entities/slera_list_item.dart';
import '../providers/lists_provider.dart';
import 'create_list_dialog.dart';
import '../../../../l10n/app_localizations.dart';

/// Modal bottom sheet allowing users to save a Recipe or Bite to any list.
class SaveToListSheet extends ConsumerWidget {
  const SaveToListSheet({
    super.key,
    required this.itemType,
    required this.refId,
    required this.title,
    this.thumbnailUrl,
    this.authorName,
  });

  final SleraListItemType itemType;
  final String refId;
  final String title;
  final String? thumbnailUrl;
  final String? authorName;

  static Future<void> show(
    BuildContext context, {
    required SleraListItemType itemType,
    required String refId,
    required String title,
    String? thumbnailUrl,
    String? authorName,
  }) {
    if (!requireSignedInContext(context)) return Future.value();
    final t = AppLocalizations.of(context);
    return AppBottomSheet.show(
      context: context,
      title: t?.saveToCollection ?? 'Save to Collection',
      child: SaveToListSheet(
        itemType: itemType,
        refId: refId,
        title: title,
        thumbnailUrl: thumbnailUrl,
        authorName: authorName,
      ),
    );
  }

  Future<void> _toggleSave(
    BuildContext context,
    WidgetRef ref,
    SleraList list,
    bool isSaved,
    AppLocalizations t,
  ) async {
    final controller = ref.read(listsControllerProvider);
    if (isSaved) {
      final item = list.items.firstWhere(
        (i) => i.refId == refId && i.type == itemType,
      );
      await controller.removeItemFromList(
        listId: list.id,
        itemId: item.id,
      );
    } else {
      await controller.addItemToList(
        listId: list.id,
        type: itemType,
        refId: refId,
        title: title,
        thumbnailUrl: thumbnailUrl,
        authorName: authorName,
      );
      if (context.mounted) {
        SleraToast.success(
          context,
          t.savedToCollectionNamed(list.title),
          actionLabel: t.tapToView,
          openRoute: RouteNames.listDetailPath(list.id),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final listsAsync = ref.watch(userListsProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title.isNotEmpty) ...[
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.footnote.copyWith(color: ext.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // Create New List button
        SleraButton.outlined(
          onPressed: () async {
            final initialItem = SleraListItem(
              id: '',
              type: itemType,
              refId: refId,
              title: title,
              thumbnailUrl: thumbnailUrl,
              authorName: authorName,
              addedAt: DateTime.now(),
            );

            final createdId = await CreateListDialog.show(
              context,
              initialItem: initialItem,
            );

            if (createdId != null && context.mounted) {
              SleraToast.success(
                context,
                t.createdCollectionAndSaved,
                actionLabel: t.tapToView,
                openRoute: RouteNames.listDetailPath(createdId),
              );
              Navigator.of(context).pop();
            }
          },
          icon: const AppIcon(AppIcons.addCircle, size: AppIconSize.inline),
          label: t.newCollectionAction,
          width: double.infinity,
        ),
        const SizedBox(height: AppSpacing.md),

        // Lists list (non-scrolling inside AppBottomSheet's scroll view)
        listsAsync.when(
          data: (lists) {
            if (lists.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: AppEmptyState.empty(
                  iconPair: AppIcons.list,
                  title: t.noListsYet,
                  compact: true,
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: lists.length,
              separatorBuilder: (_, _) => Divider(
                height: 0.5,
                thickness: 0.5,
                indent: AppSpacing.xxl + AppSpacing.md,
                color: ext.dividerColor,
              ),
              itemBuilder: (context, index) {
                final list = lists[index];
                final isSaved = list.items.any(
                  (i) => i.refId == refId && i.type == itemType,
                );
                final hasCover =
                    list.coverImageUrl != null &&
                    list.coverImageUrl!.trim().isNotEmpty;

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => _toggleSave(context, ref, list, isSaved, t),
                  leading: hasCover
                      ? RecipeImage(
                          url: list.coverImageUrl,
                          width: AppSpacing.xxl + AppSpacing.xs,
                          height: AppSpacing.xxl + AppSpacing.xs,
                          borderRadius: AppRadius.smRadius,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: AppSpacing.xxl + AppSpacing.xs,
                          height: AppSpacing.xxl + AppSpacing.xs,
                          decoration: BoxDecoration(
                            color: ext.surfaceAltColor,
                            borderRadius: AppRadius.smRadius,
                          ),
                          child: Center(
                            child: AppIcon(
                              list.isCollaborative
                                  ? AppIcons.people
                                  : AppIcons.list,
                              selected: list.isCollaborative,
                              color: ext.primaryText,
                              size: AppIconSize.control,
                            ),
                          ),
                        ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          list.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.subheadlineEmphasized.copyWith(
                            color: ext.textPrimary,
                          ),
                        ),
                      ),
                      if (list.isCollaborative) ...[
                        const SizedBox(width: AppSpacing.xs),
                        SleraBadge(
                          label: t.sharedLabel,
                          tone: SleraBadgeTone.primary,
                          compact: true,
                        ),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    '${list.itemCount} items',
                    style: AppTypography.caption1.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                  trailing: SleraIconButton.ghost(
                    appIcon: AppIcons.bookmark,
                    selected: isSaved,
                    iconColor: isSaved ? ext.primaryText : ext.textSecondary,
                    onPressed: () =>
                        _toggleSave(context, ref, list, isSaved, t),
                  ),
                );
              },
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(child: AppleLoadingIndicator()),
          ),
          error: (e, _) => AppEmptyState.error(
            title: t.errorTitle,
            message: e.toString(),
          ),
        ),
      ],
    );
  }
}

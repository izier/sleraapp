import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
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
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // Create New List button
            OutlinedButton.icon(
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
              icon: const Icon(CupertinoIcons.plus_circle, size: 18),
              label: Text(t.newCollectionAction),
              style: OutlinedButton.styleFrom(
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.buttonRadius,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Lists list
            Flexible(
              child: listsAsync.when(
                data: (lists) {
                  if (lists.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xl,
                      ),
                      child: Center(
                        child: Text(
                          t.noListsYet,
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
                    itemCount: lists.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: 56),
                    itemBuilder: (context, index) {
                      final list = lists[index];
                      final isSaved = list.items.any(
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
                            image: list.coverImageUrl != null
                                ? DecorationImage(
                                    image: NetworkImage(
                                      list.coverImageUrl!,
                                    ),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: list.coverImageUrl == null
                              ? Icon(
                                  list.isCollaborative
                                      ? CupertinoIcons.person_2_fill
                                      : CupertinoIcons.list_bullet,
                                  color: theme.colorScheme.primary,
                                  size: 20,
                                )
                              : null,
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                list.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (list.isCollaborative) ...[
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
                                  t.sharedLabel,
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
                          '${list.itemCount} items',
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
                                ref.read(listsControllerProvider);
                            if (isSaved) {
                              final item = list.items.firstWhere(
                                (i) =>
                                    i.refId == refId &&
                                    i.type == itemType,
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
                          },
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: AppleLoadingIndicator()),
                error: (e, _) => Center(child: Text('${t.errorTitle}: $e')),
              ),
            ),
          ],
        );
  }
}

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/utils/culinary_quantity_formatter.dart';
import '../../../../shared/utils/culinary_quantity_terms.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../../../../shared/utils/string_utils.dart';
import '../../../../shared/utils/allergen_dictionary.dart';
import '../../../../shared/models/integrated_ingredient.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/inputs/unified_item_sheet.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/list_items/ingredient_status_card.dart';
import '../../../../shared/widgets/list_items/slera_swipe_card.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../domain/entities/regional_price_index.dart';
import '../../domain/entities/shopping_item.dart';
import '../../domain/services/shopping_aisle_sorter.dart';
import '../providers/market_trends_provider.dart';
import '../providers/shopping_list_provider.dart';
import '../providers/shopping_price_estimate_provider.dart';
import '../providers/shopping_selection_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import 'subwidgets/shopping_product_mapping_sheet.dart';
import 'subwidgets/shopping_summary_card.dart';
import '../../../chat/presentation/widgets/share_to_chat_sheet.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../search/domain/entities/search_history_entry.dart';
import '../../../search/presentation/providers/search_history_provider.dart';
import '../../../kitchen/presentation/utils/kitchen_voice_add_helper.dart';
import '../../../../services/audio/sound_service.dart';

final shoppingInStoreModeProvider = StateProvider.autoDispose<bool>(
  (ref) => false,
);

String _shoppingErrorMessage(Object error, AppLocalizations t) {
  if (error is ShoppingListConflictException) {
    return t.shoppingUpdateConflict;
  }
  return t.errorSomethingWentWrong;
}

String _shoppingQuantityIntent(double quantity, String unit) {
  if (CulinaryQuantityTerms.isAsNeededUnit(unit)) return 'as_needed';
  if (quantity > 0) return 'measured';
  return 'unspecified';
}

class ShoppingListTabContent extends ConsumerStatefulWidget {
  const ShoppingListTabContent({super.key, this.primary});

  /// Overrides whether the internal list attaches to the route's primary scroll
  /// controller. Useful when multiple kitchen lists share one screen.
  final bool? primary;

  static Future<void> showAddSheet(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;
    if (!requireSignedInUser(context, ref)) {
      return;
    }

    final data = await UnifiedItemSheet.show(
      context,
      title: t.shoppingQuickAddTitle,
      type: UnifiedItemType.shopping,
      useNavbarPadding: true,
      unitOptions: UnitConverter.allKitchenUnits,
    );

    if (data == null || !context.mounted) return;

    final qtyLabel = data.unit.isNotEmpty
        ? '${data.quantity == data.quantity.toInt() ? data.quantity.toInt() : data.quantity} ${data.unit}'
        : '${data.quantity == data.quantity.toInt() ? data.quantity.toInt() : data.quantity}';
    try {
      await ref
          .read(shoppingListControllerProvider)
          .addItem(
            name: data.name.toLowerCase(),
            quantity: qtyLabel,
            category: data.category,
            storageType: data.storageType,
            price: data.price,
            currency: data.currency,
            city: data.city,
            district: data.district,
            subdistrict: data.subdistrict,
          );
      if (context.mounted) {
        SleraToast.success(context, t.shoppingItemAdded);
      }
    } catch (e) {
      if (context.mounted) {
        SleraToast.error(context, _shoppingErrorMessage(e, t));
      }
    }
  }

  @override
  ConsumerState<ShoppingListTabContent> createState() =>
      _ShoppingListTabContentState();
}

class _ShoppingListTabContentState
    extends ConsumerState<ShoppingListTabContent> {
  final _searchController = TextEditingController();
  var _isPuttingAway = false;
  var _isDeletingSelected = false;
  String _groupBy = 'Status'; // 'Status', 'InStore', 'Category', 'Storage', 'Recipe'
  String _searchQuery = '';
  final Set<String> _collapsedSections = {};

  void _selectGroupBy(String nextGroup) {
    setState(() {
      _groupBy = nextGroup;
      if (nextGroup == 'InStore') {
        _collapsedSections.add('instore:in_cart');
      }
    });
    ref.read(shoppingInStoreModeProvider.notifier).state =
        nextGroup == 'InStore';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSelection(String id) {
    final selected = ref.read(selectedShoppingItemIdsProvider);
    final next = Set<String>.from(selected);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    ref.read(selectedShoppingItemIdsProvider.notifier).state = next;
  }

  Future<void> _deleteSelected() async {
    final selected = ref.read(selectedShoppingItemIdsProvider);
    if (selected.isEmpty || _isDeletingSelected) return;

    final t = AppLocalizations.of(context)!;
    final confirmed = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.delete,
      message: t.deleteSelectedItemsConfirmation(selected.length),
      confirmText: t.delete,
      isDestructive: true,
    );

    if (confirmed == true) {
      final controller = ref.read(shoppingListControllerProvider);
      final selectedSnapshot = Set<String>.from(selected);
      setState(() => _isDeletingSelected = true);
      ref.read(selectedShoppingItemIdsProvider.notifier).state = {};
      try {
        await controller.deleteItems(selectedSnapshot);
      } catch (e) {
        if (mounted) {
          ref.read(selectedShoppingItemIdsProvider.notifier).state =
              selectedSnapshot;
          SleraToast.error(context, _shoppingErrorMessage(e, t));
        }
      } finally {
        if (mounted) setState(() => _isDeletingSelected = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    ref.listen<bool>(shoppingInStoreModeProvider, (_, next) {
      if (next && _groupBy != 'InStore') {
        setState(() {
          _groupBy = 'InStore';
          _collapsedSections.add('instore:in_cart');
        });
      } else if (!next && _groupBy == 'InStore') {
        setState(() => _groupBy = 'Status');
      }
    });
    final inStoreActive = ref.watch(shoppingInStoreModeProvider);
    final effectiveGroupBy = inStoreActive ? 'InStore' : _groupBy;
    ref.listen<AsyncValue<List<ShoppingListItem>>>(shoppingListProvider, (
      _,
      next,
    ) {
      final listItems = next.asData?.value;
      if (listItems == null) return;
      final selected = ref.read(selectedShoppingItemIdsProvider);
      if (selected.isEmpty) return;
      final validIds = listItems.map((i) => i.id).toSet();
      final pruned = selected.where(validIds.contains).toSet();
      if (pruned.length != selected.length) {
        ref.read(selectedShoppingItemIdsProvider.notifier).state = pruned;
      }
    });
    final itemsAsync = ref.watch(shoppingListProvider);
    final isSelectionMode = ref.watch(shoppingSelectionModeProvider);
    final selectedIds = ref.watch(selectedShoppingItemIdsProvider);

    String getLabel(String key) {
      return switch (key) {
        'Status' => t.pantryGroupStatus,
        'Category' => t.pantryGroupCategory,
        'Storage' => t.pantryGroupStorage,
        'Recipe' => t.plan,
        'Produce' => t.categoryProduce,
        'Protein' => t.categoryProtein,
        'Pantry' => t.categoryPantry,
        'Dairy' => t.categoryDairy,
        'Frozen' => t.categoryFrozen,
        'Beverages' => t.categoryBeverages,
        'Other' => t.categoryOther,
        'Fridge' => t.storageFridge,
        'Dry' => t.storageDry,
        _ => key,
      };
    }

    return itemsAsync.when(
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AppEmptyState.error(
            title: t.errorSomethingWentWrong,
            message: error.toString(),
            action: SleraButton.outlined(
              label: t.tryAgain,
              onPressed: () => ref.invalidate(shoppingListProvider),
            ),
          ),
        ),
      ),
      data: (items) {
        final ext = AppThemeExtension.of(context);
        final personalization =
            ref.watch(personalizationProvider).asData?.value ??
            UserPersonalization.empty();
        final tripEstimate = ref
            .watch(shoppingTripPriceEstimateProvider)
            .asData
            ?.value;
        final estimateItems =
            tripEstimate?.items ?? const <ShoppingItemPriceEstimate>[];
        final priceEstimateByItemId = {
          for (final estimate in estimateItems) estimate.itemId: estimate,
        };
        final lowerQuery = _searchQuery.trim().toLowerCase();
        final hasQuery = lowerQuery.isNotEmpty;
        final filteredItems = hasQuery ? <ShoppingListItem>[] : items;
        final unchecked = <ShoppingListItem>[];
        final checked = <ShoppingListItem>[];
        for (final item in items) {
          if (hasQuery) {
            if (!item.name.toLowerCase().contains(lowerQuery)) {
              continue;
            }
            filteredItems.add(item);
          }
          if (item.isChecked) {
            checked.add(item);
          } else {
            unchecked.add(item);
          }
        }

        Widget buildTile(ShoppingListItem item) {
          return RepaintBoundary(
            key: ValueKey(item.id),
            child: _ShoppingItemTile(
              item: item,
              personalization: personalization,
              priceEstimate: priceEstimateByItemId[item.id],
              isSelected: selectedIds.contains(item.id),
              selectionMode: isSelectionMode,
              onSelectionChanged: (_) => _toggleSelection(item.id),
              onLongPress: () => _toggleSelection(item.id),
            ),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            final screenClass = SleraBreakpoints.classifyWidth(availableWidth);
            final isMini = screenClass.isMini;
            final isCompact = screenClass.isCompact;
            final horizontalPadding = math.max(
              AppSpacing.screenPadding,
              (availableWidth - 760.0) / 2,
            );
            final actionButtonSize = (isMini || isCompact)
                ? SleraIconButtonSize.small
                : SleraIconButtonSize.medium;
            final actionGap = (isMini || isCompact)
                ? AppSpacing.xs
                : AppSpacing.xs6;

            Widget buildSearchField() {
              return AppSearchBar(
                controller: _searchController,
                hintText: t.searchTitle,
                onChanged: (value) => setState(() => _searchQuery = value),
                onSubmitted: (value) {
                  final trimmed = value.trim();
                  if (trimmed.isNotEmpty) {
                    ref
                        .read(
                          searchHistoryProvider(SearchScope.shopping).notifier,
                        )
                        .addQuery(trimmed);
                  }
                },
                onClear: () => setState(() => _searchQuery = ''),
              );
            }

            List<Widget> buildSelectionActions() {
              return [
                SleraButton.ghost(
                  size: SleraButtonSize.small,
                  label: t.cancel,
                  onPressed: _isDeletingSelected
                      ? null
                      : () {
                          ref
                                  .read(
                                    selectedShoppingItemIdsProvider.notifier,
                                  )
                                  .state =
                              {};
                        },
                ),
                SizedBox(width: actionGap),
                SleraIconButton.tonal(
                  size: actionButtonSize,
                  appIcon: AppIcons.send,
                  tooltip: t.shareListToChat,
                  onPressed: selectedIds.isEmpty
                      ? null
                      : () {
                          final selectedItems = items
                              .where((i) => selectedIds.contains(i.id))
                              .map(
                                (i) => i.quantity.isNotEmpty
                                    ? '${i.quantity} ${i.name}'
                                    : i.name,
                              )
                              .toList();
                          ShareToChatSheet.show(
                            context,
                            content: ShareableShoppingListContent(
                              title: t.householdShoppingListTitle,
                              items: selectedItems,
                            ),
                          );
                        },
                ),
                SizedBox(width: actionGap),
                SleraIconButton.tonal(
                  size: actionButtonSize,
                  appIcon: AppIcons.delete,
                  iconColor: ext.errorText,
                  tooltip: t.delete,
                  onPressed: _isDeletingSelected ? null : _deleteSelected,
                ),
              ];
            }

            final slivers = <Widget>[
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  AppSpacing.md,
                  horizontalPadding,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (items.isNotEmpty && _searchQuery.isEmpty) ...[
                        ShoppingSummaryCard(items: items),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (isMini && isSelectionMode) ...[
                        buildSearchField(),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: buildSelectionActions(),
                        ),
                      ] else
                        Row(
                          children: [
                            Expanded(child: buildSearchField()),
                            SizedBox(width: isMini ? AppSpacing.xs : AppSpacing.sm),
                            if (isSelectionMode)
                              ...buildSelectionActions()
                            else if (isMini) ...[
                              SleraIconButton.tonal(
                                size: SleraIconButtonSize.small,
                                appIcon: AppIcons.add,
                                tooltip: t.shoppingAddItem,
                                onPressed: () =>
                                    ShoppingListTabContent.showAddSheet(
                                      context,
                                      ref,
                                    ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              SleraHeaderPopupButton<String>(
                                size: SleraIconButtonSize.small,
                                appIcon: AppIcons.more,
                                tooltip: t.menu,
                                onSelected: (value) {
                                  switch (value) {
                                    case 'voice':
                                      runKitchenVoiceAddFlow(
                                        context,
                                        ref,
                                        isShopping: true,
                                      );
                                      break;
                                    case 'batch':
                                      runKitchenTextBatchAddFlow(
                                        context,
                                        ref,
                                        isShopping: true,
                                      );
                                      break;
                                    case 'share':
                                      if (items.isNotEmpty) {
                                        ShareToChatSheet.show(
                                          context,
                                          content: ShareableShoppingListContent(
                                            title: t.householdShoppingListTitle,
                                            items: items
                                                .map(
                                                  (i) => i.quantity.isNotEmpty
                                                      ? '${i.quantity} ${i.name}'
                                                      : i.name,
                                                )
                                                .toList(),
                                            estimatedCost:
                                                tripEstimate?.totalEstimated,
                                            currency:
                                                tripEstimate?.currency ?? '\$',
                                          ),
                                        );
                                      }
                                      break;
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem<String>(
                                    value: 'voice',
                                    child: Row(
                                      children: [
                                        AppIcon(
                                          AppIcons.mic,
                                          size: AppIconSize.inline,
                                          color: ext.textPrimary,
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: Text(
                                            t.voiceItemTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem<String>(
                                    value: 'batch',
                                    child: Row(
                                      children: [
                                        AppIcon(
                                          AppIcons.docText,
                                          size: AppIconSize.inline,
                                          color: ext.textPrimary,
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: Text(
                                            t.textBatchAddTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (items.isNotEmpty)
                                    PopupMenuItem<String>(
                                      value: 'share',
                                      child: Row(
                                        children: [
                                          AppIcon(
                                            AppIcons.send,
                                            size: AppIconSize.inline,
                                            color: ext.textPrimary,
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                            child: Text(
                                              t.shareListToChat,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ] else ...[
                              SleraIconButton.tonal(
                                size: actionButtonSize,
                                appIcon: AppIcons.mic,
                                tooltip: t.voiceItemTitle,
                                onPressed: () => runKitchenVoiceAddFlow(
                                  context,
                                  ref,
                                  isShopping: true,
                                ),
                              ),
                              SizedBox(width: actionGap),
                              SleraIconButton.tonal(
                                size: actionButtonSize,
                                appIcon: AppIcons.docText,
                                tooltip: t.textBatchAddTitle,
                                onPressed: () => runKitchenTextBatchAddFlow(
                                  context,
                                  ref,
                                  isShopping: true,
                                ),
                              ),
                              SizedBox(width: actionGap),
                              SleraIconButton.tonal(
                                size: actionButtonSize,
                                appIcon: AppIcons.send,
                                tooltip: t.shareListToChat,
                                onPressed: items.isEmpty
                                    ? null
                                    : () {
                                        ShareToChatSheet.show(
                                          context,
                                          content: ShareableShoppingListContent(
                                            title: t.householdShoppingListTitle,
                                            items: items
                                                .map(
                                                  (i) => i.quantity.isNotEmpty
                                                      ? '${i.quantity} ${i.name}'
                                                      : i.name,
                                                )
                                                .toList(),
                                            estimatedCost:
                                                tripEstimate?.totalEstimated,
                                            currency:
                                                tripEstimate?.currency ?? '\$',
                                          ),
                                        );
                                      },
                              ),
                              SizedBox(width: actionGap),
                              SleraIconButton.tonal(
                                size: actionButtonSize,
                                appIcon: AppIcons.add,
                                tooltip: t.shoppingAddItem,
                                onPressed: () =>
                                    ShoppingListTabContent.showAddSheet(
                                      context,
                                      ref,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          SleraFilterChip(
                            label: t.shoppingToBuy,
                            appIcon: AppIcons.check,
                            selected: effectiveGroupBy == 'Status',
                            onSelected: () => _selectGroupBy('Status'),
                          ),
                          SleraFilterChip(
                            label: t.shoppingInStoreMode,
                            appIcon: AppIcons.store,
                            selected: effectiveGroupBy == 'InStore',
                            onSelected: () => _selectGroupBy('InStore'),
                          ),
                          SleraFilterChip(
                            label: t.pantryGroupCategory,
                            appIcon: AppIcons.grid,
                            selected: effectiveGroupBy == 'Category',
                            onSelected: () => _selectGroupBy('Category'),
                          ),
                          SleraFilterChip(
                            label: t.pantryGroupStorage,
                            appIcon: AppIcons.kitchen,
                            selected: effectiveGroupBy == 'Storage',
                            onSelected: () => _selectGroupBy('Storage'),
                          ),
                          SleraFilterChip(
                            label: t.plan,
                            appIcon: AppIcons.calendar,
                            selected: effectiveGroupBy == 'Recipe',
                            onSelected: () => _selectGroupBy('Recipe'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ),
                ),
              ),
            ];

            void addSectionSlivers({
              required String sectionKey,
              required String title,
              required List<ShoppingListItem> sectionItems,
              Widget? trailing,
              double bottomSpacing = 0,
            }) {
              final isExpanded = !_collapsedSections.contains(sectionKey);
              slivers.add(
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InkWell(
                          onTap: () => setState(() {
                            if (isExpanded) {
                              _collapsedSections.add(sectionKey);
                            } else {
                              _collapsedSections.remove(sectionKey);
                            }
                          }),
                          borderRadius: AppRadius.smRadius,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xs,
                            ),
                            child: Row(
                              children: [
                                AppIcon(
                                  isExpanded
                                      ? AppIcons.chevronDown
                                      : AppIcons.forward,
                                  size: AppIconSize.xs,
                                  color: ext.textSecondary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.footnoteEmphasized
                                        .copyWith(
                                          color: ext.textSecondary,
                                          letterSpacing: 0.4,
                                        ),
                                  ),
                                ),
                                if (trailing != null)
                                  Flexible(flex: 0, child: trailing),
                                if (!isExpanded && sectionItems.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: AppSpacing.sm,
                                    ),
                                    child: SleraBadge(
                                      label: '${sectionItems.length}',
                                      tone: SleraBadgeTone.primary,
                                      compact: true,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ],
                    ),
                  ),
                ),
              );

              if (isExpanded && sectionItems.isNotEmpty) {
                slivers.add(
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                    sliver: SliverList.builder(
                      itemCount: sectionItems.length,
                      itemBuilder: (_, index) => buildTile(sectionItems[index]),
                    ),
                  ),
                );
              }

              if (bottomSpacing > 0) {
                slivers.add(
                  SliverToBoxAdapter(child: SizedBox(height: bottomSpacing)),
                );
              }
            }

            if (items.isEmpty) {
              slivers.add(
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  sliver: SliverToBoxAdapter(
                    child: AppEmptyState.empty(
                      iconPair: AppIcons.shopping,
                      title: t.shoppingEmptyTitle,
                      message: t.shoppingEmptyMessage,
                      isFullPage: true,
                      action: SleraButton.filled(
                        onPressed: () async {
                          if (!requireSignedInUser(context, ref)) {
                            return;
                          }
                          try {
                            await ref
                                .read(shoppingListControllerProvider)
                                .seedEssentials();
                          } catch (e) {
                            if (context.mounted) {
                              SleraToast.error(
                                context,
                                _shoppingErrorMessage(e, t),
                              );
                            }
                          }
                        },
                        icon: const AppIcon(
                          AppIcons.aiSparkles,
                          size: AppIconSize.inline,
                          color: AppColors.textOnPrimary,
                        ),
                        label: t.shoppingAddEssentials,
                      ),
                    ),
                  ),
                ),
              );
            } else if (filteredItems.isEmpty && _searchQuery.isNotEmpty) {
              slivers.add(
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  sliver: SliverToBoxAdapter(
                    child: AppEmptyState.searchEmpty(
                      query: _searchQuery,
                      title: t.shoppingSearchEmpty(_searchQuery),
                      message: t.noSearchResultsHint,
                      isFullPage: true,
                      onClear: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
                  ),
                ),
              );
            } else if (effectiveGroupBy == 'InStore') {
              final layout = ShoppingAisleSorter.groupForInStoreMode(
                filteredItems,
              );
              for (var i = 0; i < layout.aisleGroups.length; i++) {
                final group = layout.aisleGroups[i];
                addSectionSlivers(
                  sectionKey: 'instore:${group.aisle}',
                  title: getLabel(group.aisle),
                  sectionItems: group.items,
                  trailing: SleraBadge(
                    label: '${group.items.length}',
                    tone: SleraBadgeTone.neutral,
                    compact: true,
                  ),
                  bottomSpacing:
                      (i < layout.aisleGroups.length - 1 ||
                          layout.inCartItems.isNotEmpty)
                      ? AppSpacing.lg
                      : 0,
                );
              }
              if (layout.inCartItems.isNotEmpty) {
                addSectionSlivers(
                  sectionKey: 'instore:in_cart',
                  title: t.shoppingInCartSection,
                  sectionItems: layout.inCartItems,
                  trailing: SleraButton.ghost(
                    size: SleraButtonSize.small,
                    isLoading: _isPuttingAway,
                    onPressed: _isPuttingAway ? null : () => _clearBought(t),
                    icon: const AppIcon(
                      AppIcons.downloadDoc,
                      size: AppIconSize.inline,
                    ),
                    label: t.shoppingPutAwayBought,
                  ),
                );
              }
            } else if (effectiveGroupBy == 'Status') {
              if (unchecked.isNotEmpty) {
                addSectionSlivers(
                  sectionKey: 'status:to_buy',
                  title: t.shoppingToBuy,
                  sectionItems: unchecked,
                  bottomSpacing: checked.isNotEmpty ? AppSpacing.lg : 0,
                );
              }
              if (checked.isNotEmpty) {
                addSectionSlivers(
                  sectionKey: 'status:done',
                  title: t.shoppingDone,
                  sectionItems: checked,
                  trailing: SleraButton.ghost(
                    size: SleraButtonSize.small,
                    isLoading: _isPuttingAway,
                    onPressed: _isPuttingAway ? null : () => _clearBought(t),
                    icon: const AppIcon(
                      AppIcons.downloadDoc,
                      size: AppIconSize.inline,
                    ),
                    label: t.shoppingPutAwayBought,
                  ),
                );
              }
            } else {
              final groups = _getGroups(filteredItems);
              for (var i = 0; i < groups.length; i++) {
                final group = groups[i];
                addSectionSlivers(
                  sectionKey: '$effectiveGroupBy:${group.key}',
                  title: getLabel(group.key),
                  sectionItems: group.value,
                  bottomSpacing: i < groups.length - 1 ? AppSpacing.lg : 0,
                );
              }
            }

            slivers.add(
              SliverToBoxAdapter(
                child: SizedBox(
                  height: FloatingNavBar.totalHeight(context) + AppSpacing.md,
                ),
              ),
            );

            return CustomScrollView(
              primary: widget.primary,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: slivers,
            );
          },
        );
      },
    );
  }

  Future<void> _clearBought(AppLocalizations t) async {
    if (_isPuttingAway) return;
    setState(() => _isPuttingAway = true);
    try {
      final added = await ref
          .read(shoppingListControllerProvider)
          .clearBoughtItemsToPantry();
      if (!mounted) return;
      if (added.addedToPantry > 0) {
        ref
            .read(soundServiceProvider)
            .play(SleraSound.inventoryTransfer, haptic: SleraHaptic.medium);
      }
      final message = added.keptForRetry > 0
          ? t.shoppingBoughtPartiallyClearedToPantry(
              added.addedToPantry,
              added.keptForRetry,
            )
          : t.shoppingBoughtClearedToPantry(added.addedToPantry);
      if (added.addedToPantry == 0 && added.keptForRetry > 0) {
        SleraToast.error(context, message);
      } else if (added.keptForRetry > 0) {
        SleraToast.warning(
          context,
          message,
          actionLabel: t.tapToView,
          openRoute: '${RouteNames.kitchen}?tab=pantry',
        );
      } else {
        SleraToast.success(
          context,
          message,
          actionLabel: t.tapToView,
          openRoute: '${RouteNames.kitchen}?tab=pantry',
        );
      }
    } catch (e) {
      if (!mounted) return;
      SleraToast.error(context, _shoppingErrorMessage(e, t));
    } finally {
      if (mounted) {
        setState(() => _isPuttingAway = false);
      }
    }
  }

  List<MapEntry<String, List<ShoppingListItem>>> _getGroups(
    List<ShoppingListItem> items,
  ) {
    final groups = <String, List<ShoppingListItem>>{};
    for (final item in items) {
      String key;
      if (_groupBy == 'Category') {
        key = item.category;
      } else if (_groupBy == 'Storage') {
        key = item.storageType;
      } else if (_groupBy == 'Recipe') {
        key = item.recipeTitle ?? 'Manual';
      } else {
        key = item.isChecked ? 'Done' : 'To buy';
      }
      groups.putIfAbsent(key, () => []).add(item);
    }
    final sortedEntries = groups.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return sortedEntries;
  }
}

class _ShoppingItemTile extends ConsumerStatefulWidget {
  const _ShoppingItemTile({
    required this.item,
    required this.personalization,
    this.priceEstimate,
    this.isSelected = false,
    this.selectionMode = false,
    this.onSelectionChanged,
    this.onLongPress,
  });

  final ShoppingListItem item;
  final UserPersonalization personalization;
  final ShoppingItemPriceEstimate? priceEstimate;
  final bool isSelected;
  final bool selectionMode;
  final ValueChanged<bool?>? onSelectionChanged;
  final VoidCallback? onLongPress;

  @override
  ConsumerState<_ShoppingItemTile> createState() => _ShoppingItemTileState();
}

class _ShoppingItemTileState extends ConsumerState<_ShoppingItemTile> {
  bool? _optimisticChecked;
  double? _optimisticPrice;
  String? _optimisticCurrency;

  @override
  void didUpdateWidget(_ShoppingItemTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id ||
        oldWidget.item.isChecked != widget.item.isChecked) {
      _optimisticChecked = null;
    }
    if (oldWidget.item.id != widget.item.id ||
        oldWidget.item.price != widget.item.price ||
        oldWidget.item.currency != widget.item.currency) {
      _optimisticPrice = null;
      _optimisticCurrency = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isChecked = _optimisticChecked ?? item.isChecked;
    final effectiveItemPrice = _optimisticPrice ?? item.price;
    final effectiveItemCurrency = _optimisticCurrency ?? item.currency;
    final t = AppLocalizations.of(context)!;
    final personalization = widget.personalization;
    final languageCode = Localizations.localeOf(context).languageCode;
    final ext = AppThemeExtension.of(context);
    final statusColor = isChecked ? ext.successText : ext.warningText;

    final estimatedPrice = widget.priceEstimate?.estimatedPrice ?? 0;
    final estimatedCurrency = widget.priceEstimate?.currency ?? 'IDR';
    final double basePrice =
        effectiveItemPrice != null && effectiveItemPrice > 0
        ? effectiveItemPrice
        : (estimatedPrice > 0 ? estimatedPrice.toDouble() : 0.0);
    final String baseCurrency =
        effectiveItemPrice != null && effectiveItemPrice > 0
        ? effectiveItemCurrency
        : estimatedCurrency;

    final String? priceLabel;
    if (basePrice > 0) {
      priceLabel = formatShoppingCurrency(
        basePrice,
        baseCurrency,
        personalization,
      );
    } else {
      priceLabel = null;
    }
    final quantityLabel = item.quantity.isEmpty
        ? ''
        : CulinaryQuantityFormatter.displayStoredQuantity(
            quantity: item.quantity,
            isMetric: personalization.isMetric,
            region: personalization.region,
            languageCode: languageCode,
            style: personalization.quantityDisplayStyle,
          );
    final recipeCoverageLabel =
        item.recipeId != null &&
            (item.recipeNeededQuantityValue > 0 ||
                item.recipeNeededQuantityUnit.isNotEmpty)
        ? CulinaryQuantityFormatter.displayAmount(
            quantity: item.recipeNeededQuantityValue,
            unit: item.recipeNeededQuantityUnit,
            isMetric: personalization.isMetric,
            region: personalization.region,
            languageCode: languageCode,
            style: personalization.quantityDisplayStyle,
          )
        : '';
    final recipeCoverageSubtitle =
        recipeCoverageLabel.isNotEmpty && recipeCoverageLabel != quantityLabel
        ? t.shoppingRecipeCoverage(recipeCoverageLabel)
        : '';

    String getLabel(String key) {
      return switch (key) {
        'Status' => t.pantryGroupStatus,
        'Category' => t.pantryGroupCategory,
        'Storage' => t.pantryGroupStorage,
        'Produce' => t.categoryProduce,
        'Protein' => t.categoryProtein,
        'Pantry' => t.categoryPantry,
        'Dairy' => t.categoryDairy,
        'Frozen' => t.categoryFrozen,
        'Beverages' => t.categoryBeverages,
        'Other' => t.categoryOther,
        'Fridge' => t.storageFridge,
        'Dry' => t.storageDry,
        _ => t.categoryOther,
      };
    }

    final String? attributionLabel;
    final AppIconPair? attributionAppIcon;
    final bool attributionIconSelected;
    if (item.isChecked &&
        item.boughtByName != null &&
        item.boughtByName!.isNotEmpty) {
      attributionLabel = t.shoppingBoughtBy(item.boughtByName!);
      attributionAppIcon = AppIcons.bag;
      attributionIconSelected = true;
    } else if (item.addedByName != null && item.addedByName!.isNotEmpty) {
      attributionLabel = t.shoppingAddedBy(item.addedByName!);
      attributionAppIcon = AppIcons.profile;
      attributionIconSelected = false;
    } else {
      attributionLabel = null;
      attributionAppIcon = null;
      attributionIconSelected = false;
    }

    final isMini = SleraBreakpoints.of(context).isMini;
    final badge = _buildBadge(context, ref, t, item);
    final pricePill = !widget.selectionMode
        ? _CompactPricePill(
            key: ValueKey('shopping_price_pill_${item.id}'),
            label: priceLabel ?? t.shoppingLogPriceShort,
            hasRecordedPrice:
                effectiveItemPrice != null && effectiveItemPrice > 0,
            tooltip: t.shoppingCapturePriceAction,
            onTap: () => _showActualPriceSheet(context, ref, t),
          )
        : null;
    final swipeCard = SleraSwipeCard(
      dismissKey: ValueKey('shopping_dismiss_${item.id}'),
      enabled: !widget.selectionMode,
      startToEndAction: SleraSwipeAction(
        backgroundColor: (isChecked ? AppColors.warning : AppColors.success)
            .withValues(alpha: 0.90),
        icon: isChecked ? AppIcons.undo : AppIcons.checkCircle,
        selected: !isChecked,
        foregroundColor: AppColors.textOnPrimary,
        label: isChecked ? t.shoppingStatusToBuy : t.shoppingStatusBought,
      ),
      endToStartAction: SleraSwipeAction(
        backgroundColor: AppColors.error.withValues(alpha: 0.90),
        icon: AppIcons.delete,
        foregroundColor: AppColors.textOnPrimary,
        label: t.delete,
      ),
      confirmDismiss: (direction) async {
        HapticFeedback.mediumImpact();
        if (direction == DismissDirection.startToEnd) {
          await _toggle(context, t, !isChecked);
        } else if (direction == DismissDirection.endToStart) {
          try {
            await ref
                .read(shoppingListControllerProvider)
                .deleteItem(item.id);
          } catch (e) {
            if (context.mounted) {
              SleraToast.error(context, _shoppingErrorMessage(e, t));
            }
          }
        }
        return false;
      },
      child: IngredientStatusCard(
        title: item.name.capitalizeAll(),
        subtitle: [
          if (quantityLabel.isNotEmpty) quantityLabel,
          if (recipeCoverageSubtitle.isNotEmpty) recipeCoverageSubtitle,
          getLabel(item.category),
        ].join(' - '),
        appIcon: isChecked ? AppIcons.check : AppIcons.shopping,
        statusLabel: isChecked ? t.shoppingStatusBought : t.shoppingStatusToBuy,
        statusColor: statusColor,
        attributionLabel: attributionLabel,
        attributionAppIcon: attributionAppIcon,
        attributionIconSelected: attributionIconSelected,
        titleDecoration: isChecked ? TextDecoration.lineThrough : null,
        margin: EdgeInsets.zero,
        onTap: widget.selectionMode
            ? () => widget.onSelectionChanged?.call(!widget.isSelected)
            : () => _showOptions(context, ref, t),
        onLongPress: widget.onLongPress,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isMini && pricePill != null) ...[
              pricePill,
              const SizedBox(width: AppSpacing.xs),
            ],
            if (widget.selectionMode)
              Checkbox(
                value: widget.isSelected,
                onChanged: widget.onSelectionChanged,
              )
            else if (isMini)
              Checkbox.adaptive(
                visualDensity: VisualDensity.compact,
                value: isChecked,
                onChanged: (value) => _toggle(context, t, value ?? false),
              )
            else
              Transform.scale(
                scale: 1.2,
                child: Checkbox.adaptive(
                  value: isChecked,
                  onChanged: (value) => _toggle(context, t, value ?? false),
                ),
              ),
          ],
        ),
      ),
    );

    if (badge == null && !(isMini && pricePill != null)) {
      return swipeCard;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.sm,
            bottom: AppSpacing.xs,
          ),
          child: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ?badge,
              if (isMini && pricePill != null) pricePill,
            ],
          ),
        ),
        swipeCard,
      ],
    );
  }

  Future<void> _toggle(
    BuildContext context,
    AppLocalizations t,
    bool isChecked,
  ) async {
    ref
        .read(soundServiceProvider)
        .play(SleraSound.actionPop, haptic: SleraHaptic.selection);
    setState(() => _optimisticChecked = isChecked);
    try {
      final addedToPantry = await ref
          .read(shoppingListControllerProvider)
          .toggleItem(widget.item.id, isChecked);
      if (!context.mounted || !addedToPantry) return;
      SleraToast.success(
        context,
        t.shoppingBoughtAddedToPantry(widget.item.name),
        actionLabel: t.tapToView,
        openRoute: '${RouteNames.kitchen}?tab=pantry',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _optimisticChecked = null);
      }
      if (!context.mounted) return;
      SleraToast.error(context, _shoppingErrorMessage(e, t));
    }
  }

  void _showOptions(BuildContext context, WidgetRef ref, AppLocalizations t) {
    final item = widget.item;
    final isChecked = _optimisticChecked ?? item.isChecked;
    AppBottomSheet.showActionMenu(
      context: context,
      title: t.menu,
      useNavbarPadding: true,
      items: [
        if (item.needsMapping)
          SleraActionSheetItem(
            appIcon: AppIcons.tag,
            title: t.shoppingMapToGenericIngredient,
            onTap: () => _showProductMappingSheet(context, ref, t),
          ),
        SleraActionSheetItem(
          appIcon: AppIcons.send,
          title: t.sendToChatAction,
          onTap: () {
            ShareToChatSheet.show(
              context,
              content: ShareableShoppingListContent(
                title: item.name,
                items: [
                  item.quantity.isNotEmpty
                      ? '${item.quantity} ${item.name}'
                      : item.name,
                ],
              ),
            );
          },
        ),
        SleraActionSheetItem(
          appIcon: AppIcons.tag,
          title: t.shoppingCapturePriceAction,
          onTap: () => _showActualPriceSheet(context, ref, t),
        ),
        SleraActionSheetItem(
          appIcon: AppIcons.edit,
          title: t.edit,
          onTap: () => _showManualEditSheet(context, ref, t),
        ),
        SleraActionSheetItem(
          appIcon: AppIcons.checkCircle,
          title: isChecked ? t.shoppingStatusToBuy : t.shoppingStatusBought,
          onTap: () async => _toggle(context, t, !isChecked),
        ),
        SleraActionSheetItem(
          appIcon: AppIcons.delete,
          title: t.delete,
          destructive: true,
          onTap: () async {
            try {
              await ref
                  .read(shoppingListControllerProvider)
                  .deleteItem(item.id);
            } catch (e) {
              if (context.mounted) {
                SleraToast.error(context, _shoppingErrorMessage(e, t));
              }
            }
          },
        ),
      ],
    );
  }

  Future<void> _showActualPriceSheet(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
  ) async {
    final result = await AppBottomSheet.show<({double price, String currency})?>(
      context: context,
      title: t.shoppingActualPriceTitle,
      useNavbarPadding: true,
      child: _ActualPriceCaptureSheet(
        item: widget.item,
        personalization: widget.personalization,
        priceEstimate: widget.priceEstimate,
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _optimisticChecked = true;
        _optimisticPrice = result.price;
        _optimisticCurrency = result.currency;
      });
    }
  }

  void _showProductMappingSheet(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
  ) {
    AppBottomSheet.show<void>(
      context: context,
      title: t.productMappingTitle,
      useNavbarPadding: true,
      child: ProductMappingSheet(item: widget.item),
    );
  }

  void _showManualEditSheet(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
  ) async {
    final item = widget.item;
    final parsed = IntegratedIngredient.parseQuantity(item.quantity);
    final data = await UnifiedItemSheet.show(
      context,
      title: t.editRecipe.split(' ').first,
      type: UnifiedItemType.shopping,
      initialName: item.name,
      initialQuantity: parsed.quantity,
      initialUnit: parsed.unit,
      initialCategory: item.category,
      initialStorageType: item.storageType,
      initialPrice: item.price,
      initialCurrency: item.currency,
      initialCity: item.city,
      initialDistrict: item.district,
      initialSubdistrict: item.subdistrict,
      useNavbarPadding: true,
      unitOptions: UnitConverter.allKitchenUnits,
      isEditing: true,
    );

    if (data == null) return;
    if (!context.mounted) return;

    final updatedQuantity = data.unit.isNotEmpty
        ? '${data.quantity == data.quantity.toInt() ? data.quantity.toInt() : data.quantity} ${data.unit}'
        : '${data.quantity == data.quantity.toInt() ? data.quantity.toInt() : data.quantity}';
    final updated = item.copyWith(
      name: data.name.toLowerCase(),
      quantity: updatedQuantity,
      quantityValue: data.quantity,
      quantityUnit: data.unit,
      quantityIntent: _shoppingQuantityIntent(data.quantity, data.unit),
      category: data.category,
      storageType: data.storageType,
      price: data.price,
      city: data.city,
      district: data.district,
      subdistrict: data.subdistrict,
    );

    try {
      await ref.read(shoppingListControllerProvider).updateItem(updated);
    } catch (e) {
      if (context.mounted) {
        SleraToast.error(context, _shoppingErrorMessage(e, t));
      }
    }
  }

  Widget? _buildBadge(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
    ShoppingListItem item,
  ) {
    final personalization = widget.personalization;
    final name = item.name.toLowerCase();

    if (item.recipeTitle == 'Auto-Staple Restock') {
      return const SleraBadge(
        label: 'Auto-Staple',
        tone: SleraBadgeTone.primary,
        icon: AppIcons.refresh,
        compact: true,
      );
    }

    if (item.needsMapping) {
      return SleraBadge(
        label: t.shoppingNeedsMapping,
        tone: SleraBadgeTone.warning,
        icon: AppIcons.aiSparkles,
        compact: true,
      );
    }

    if (item.warning == 'pantry_sync_failed') {
      return SleraBadge(
        label: t.shoppingPutAwayFailedBadge,
        tone: SleraBadgeTone.error,
        icon: AppIcons.refresh,
        compact: true,
      );
    }

    final warning = item.warning;
    if (warning != null && warning.isNotEmpty) {
      if (warning.startsWith('shopping_recommendation:')) {
        return SleraBadge(
          label: warning.substring('shopping_recommendation:'.length),
          tone: SleraBadgeTone.primary,
          icon: AppIcons.aiSparkles,
          compact: true,
        );
      }
      return SleraBadge(
        label: warning,
        tone: SleraBadgeTone.error,
        icon: AppIcons.warning,
        compact: true,
      );
    }

    // Check for allergens
    for (final allergy in personalization.allergies) {
      if (AllergenDictionary.matchesAllergy(allergy, name)) {
        return SleraBadge(
          label: t.shoppingAllergenWarning(allergy),
          tone: SleraBadgeTone.error,
          icon: AppIcons.warning,
          compact: true,
        );
      }
    }

    // Check for essentials (based on cuisine)
    for (final cuisine in personalization.cuisinePreferences) {
      if (cuisine == 'Indonesian' &&
          (name.contains('rice') ||
              name.contains('shallot') ||
              name.contains('chili'))) {
        return SleraBadge(
          label: t.shoppingPersonalizedEssential,
          tone: SleraBadgeTone.primary,
          icon: AppIcons.aiSparkles,
          compact: true,
        );
      }
    }

    return null;
  }
}

// Extracted sub-widgets (ShoppingSummaryCard, ProductMappingSheet, formatShoppingCurrency)
// are imported from subwidgets/shopping_summary_card.dart and subwidgets/shopping_product_mapping_sheet.dart

class _CompactPricePill extends StatelessWidget {
  const _CompactPricePill({
    super.key,
    required this.label,
    required this.hasRecordedPrice,
    required this.tooltip,
    required this.onTap,
  });

  final String label;
  final bool hasRecordedPrice;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final bgColor = hasRecordedPrice ? ext.tonalBg : ext.surfaceAltColor;
    final borderColor =
        hasRecordedPrice ? ext.tonalBorder : ext.borderHairline;
    final textColor = hasRecordedPrice ? ext.priceColor : ext.textSecondary;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        shape: SleraShapes.pill(side: BorderSide(color: borderColor, width: 0.8)),
        child: InkWell(
          onTap: onTap,
          customBorder: SleraShapes.pill(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 96, minHeight: 30),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption1Emphasized
                      .copyWith(color: textColor)
                      .tabularFigures(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActualPriceCaptureSheet extends ConsumerStatefulWidget {
  const _ActualPriceCaptureSheet({
    required this.item,
    required this.personalization,
    this.priceEstimate,
  });

  final ShoppingListItem item;
  final UserPersonalization personalization;
  final ShoppingItemPriceEstimate? priceEstimate;

  @override
  ConsumerState<_ActualPriceCaptureSheet> createState() =>
      _ActualPriceCaptureSheetState();
}

class _ActualPriceCaptureSheetState
    extends ConsumerState<_ActualPriceCaptureSheet> {
  late final TextEditingController _priceController;
  late final TextEditingController _storeController;
  String? _errorText;
  bool _isSaving = false;

  late final String _resolvedCurrency;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    final estimate = widget.priceEstimate;
    final persCurrency = widget.personalization.currency.trim().toUpperCase();

    if (item.price != null &&
        item.price! > 0 &&
        item.currency.trim().isNotEmpty) {
      _resolvedCurrency = item.currency.trim().toUpperCase();
    } else if (estimate != null && estimate.currency.trim().isNotEmpty) {
      _resolvedCurrency = estimate.currency.trim().toUpperCase();
    } else if (persCurrency.isNotEmpty) {
      _resolvedCurrency = persCurrency;
    } else {
      _resolvedCurrency = 'IDR';
    }

    final double? prefill = (item.price != null && item.price! > 0)
        ? item.price
        : ((estimate != null && estimate.estimatedPrice > 0)
              ? estimate.estimatedPrice.toDouble()
              : null);

    _priceController = TextEditingController(
      text: prefill == null ? '' : _formatInitialNumericPrice(prefill),
    );
    _storeController = TextEditingController(text: item.storeName ?? '');
  }

  String _formatInitialNumericPrice(double value) {
    if (value == value.roundToDouble()) {
      return value.round().toString();
    }
    return value.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _priceController.dispose();
    _storeController.dispose();
    super.dispose();
  }

  String get _currencyPrefix {
    switch (_resolvedCurrency) {
      case 'IDR':
        return 'Rp';
      case 'USD':
        return '\$';
      case 'GBP':
        return '£';
      case 'EUR':
        return '€';
      default:
        return _resolvedCurrency;
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final t = AppLocalizations.of(context)!;
    final parsedPrice = parseLocalizedPriceInput(
      _priceController.text,
      currency: _resolvedCurrency,
    );
    if (parsedPrice == null) {
      setState(() => _errorText = t.shoppingActualPriceInvalid);
      return;
    }

    setState(() {
      _errorText = null;
      _isSaving = true;
    });

    final item = widget.item;
    final trimmedStore = _storeController.text.trim();
    final user = ref.read(authStateProvider).value;
    final userName = user != null
        ? (user.displayName.isNotEmpty ? user.displayName : user.username)
        : null;

    final updated = item.copyWith(
      price: parsedPrice,
      currency: _resolvedCurrency,
      isChecked: true,
      storeName: trimmedStore.isNotEmpty ? trimmedStore : item.storeName,
      boughtByUserId: user?.id ?? item.boughtByUserId,
      boughtByName: userName ?? item.boughtByName,
    );

    try {
      await ref.read(shoppingListControllerProvider).updateItem(updated);

      final ingredientId = (item.ingredientId?.trim().isNotEmpty ?? false)
          ? item.ingredientId!.trim()
          : PantryIngredientIds.localFromDisplayName(item.name);
      final parsedQty = IntegratedIngredient.parseQuantity(item.quantity);
      final unit = item.quantityUnit.trim().isNotEmpty
          ? item.quantityUnit.trim()
          : (parsedQty.unit.trim().isNotEmpty ? parsedQty.unit.trim() : 'unit');

      ref
          .read(localPriceObservationsProvider.notifier)
          .recordObservation(
            UserPriceObservation(
              ingredientId: ingredientId,
              price: parsedPrice,
              unit: unit,
              timestamp: DateTime.now(),
              storeName: trimmedStore.isNotEmpty ? trimmedStore : item.storeName,
              storeType: item.storeType ?? 'supermarket',
            ),
          );

      ref
          .read(soundServiceProvider)
          .play(SleraSound.actionPop, haptic: SleraHaptic.selection);

      if (!mounted) return;
      Navigator.of(context).pop((price: parsedPrice, currency: _resolvedCurrency));
      SleraToast.success(
        context,
        t.shoppingPriceCapturedToast(item.name.capitalizeAll()),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      SleraToast.error(context, _shoppingErrorMessage(e, t));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final item = widget.item;
    final languageCode = Localizations.localeOf(context).languageCode;
    final qtyLabel = item.quantity.isEmpty
        ? ''
        : CulinaryQuantityFormatter.displayStoredQuantity(
            quantity: item.quantity,
            isMetric: widget.personalization.isMetric,
            region: widget.personalization.region,
            languageCode: languageCode,
            style: widget.personalization.quantityDisplayStyle,
          );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          qtyLabel.isNotEmpty
              ? '${item.name.capitalizeAll()} · $qtyLabel'
              : item.name.capitalizeAll(),
          style: AppTypography.subheadlineEmphasized.copyWith(
            color: ext.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          key: ValueKey('actual_price_field_${item.id}'),
          controller: _priceController,
          labelText: t.shoppingActualPriceLabel,
          prefixText: '$_currencyPrefix ',
          errorText: _errorText,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          autofocus: true,
          onChanged: (_) {
            if (_errorText != null) {
              setState(() => _errorText = null);
            }
          },
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          key: ValueKey('actual_price_store_field_${item.id}'),
          controller: _storeController,
          labelText: t.shoppingStoreNameOptionalLabel,
          hintText: t.shoppingStoreNameHint,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: AppSpacing.lg),
        SleraButton.filled(
          key: ValueKey('actual_price_save_${item.id}'),
          label: t.shoppingSaveAndCheckOff,
          isLoading: _isSaving,
          width: double.infinity,
          onPressed: _isSaving ? null : _save,
        ),
      ],
    );
  }
}

/// Parses localized price input distinguishing thousands separators (e.g.
/// `"25.000"` in IDR or `"25,000"` in USD) from decimal separators (e.g.
/// `"12,50"` or `"25.000,50"`).
double? parseLocalizedPriceInput(String rawInput, {String currency = 'IDR'}) {
  var raw = rawInput
      .trim()
      .replaceAll(
        RegExp(r'^(?:rp\.?|idr|usd|eur|gbp|\$|€|£)\s*', caseSensitive: false),
        '',
      )
      .replaceAll(RegExp(r'\s+'), '');
  if (raw.isEmpty) return null;

  final dotThousands = RegExp(r'^\d{1,3}(?:\.\d{3})+$');
  final commaThousands = RegExp(r'^\d{1,3}(?:,\d{3})+$');
  final bothSeparators = raw.contains('.') && raw.contains(',');

  if (bothSeparators) {
    final lastDot = raw.lastIndexOf('.');
    final lastComma = raw.lastIndexOf(',');
    final lastSep = lastDot > lastComma ? '.' : ',';
    final otherSep = lastSep == '.' ? ',' : '.';
    final trailingDigits = raw.length - (raw.lastIndexOf(lastSep) + 1);
    if (trailingDigits >= 1 && trailingDigits <= 2) {
      raw = raw.replaceAll(otherSep, '').replaceAll(lastSep, '.');
    } else {
      raw = raw.replaceAll('.', '').replaceAll(',', '');
    }
  } else if (dotThousands.hasMatch(raw)) {
    raw = raw.replaceAll('.', '');
  } else if (commaThousands.hasMatch(raw)) {
    raw = raw.replaceAll(',', '');
  } else if (raw.contains(',')) {
    raw = raw.replaceAll(',', '.');
  }

  final parsed = double.tryParse(raw);
  if (parsed == null || !parsed.isFinite || parsed <= 0) return null;
  return parsed;
}

import 'dart:async';

import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/utils/culinary_quantity_formatter.dart';
import '../../../../shared/utils/culinary_quantity_terms.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../../../../shared/utils/string_utils.dart';
import '../../../../shared/utils/allergen_dictionary.dart';
import '../../../../shared/models/integrated_ingredient.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/inputs/kitchen_quick_add_card.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/inputs/unified_item_sheet.dart';
import '../../../../shared/widgets/inputs/voice_item_capture_sheet.dart';
import '../../../../shared/widgets/inputs/voice_item_batch_review_sheet.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/list_items/ingredient_status_card.dart';
import '../../domain/entities/regional_price_index.dart';
import '../../domain/entities/shopping_item.dart';
import '../providers/shopping_list_provider.dart';
import '../providers/shopping_price_estimate_provider.dart';
import '../providers/shopping_selection_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import 'subwidgets/shopping_product_mapping_sheet.dart';
import 'subwidgets/shopping_summary_card.dart';
import '../../../chat/presentation/widgets/share_to_chat_sheet.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';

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

  static void showAddSheet(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;
    final data = await UnifiedItemSheet.show(
      context,
      title: t.shoppingQuickAddTitle,
      type: UnifiedItemType.shopping,
      useNavbarPadding: true,
      unitOptions: const [
        'g',
        'kg',
        'ml',
        'l',
        'pcs',
        'tbsp',
        'tsp',
        'cup',
        'lb',
        'oz',
        'pt',
        'qt',
        'gal',
        'pinch',
        'dash',
        'handful',
        'clove',
        'bunch',
        'pack',
        'bag',
        'sack',
        'sachet',
        'pouch',
        'carton',
        'box',
        'bulb',
        'head',
        'dozen',
        'can',
        'jar',
        'bottle',
        'slice',
        'butir',
        'siung',
        'ikat',
        'bungkus',
        'potong',
        'kaleng',
        'botol',
        'cubit',
        'genggam',
      ],
    );

    if (data == null) return;

    await ref
        .read(shoppingListControllerProvider)
        .addItem(
          name: data.name.toLowerCase(),
          quantity: data.unit.isNotEmpty
              ? '${data.quantity == data.quantity.toInt() ? data.quantity.toInt() : data.quantity} ${data.unit}'
              : '${data.quantity == data.quantity.toInt() ? data.quantity.toInt() : data.quantity}',
          category: data.category,
          storageType: data.storageType,
        );
  }

  @override
  ConsumerState<ShoppingListTabContent> createState() =>
      _ShoppingListTabContentState();
}

class _ShoppingListTabContentState
    extends ConsumerState<ShoppingListTabContent> {
  final _itemController = TextEditingController();
  final _searchController = TextEditingController();
  var _isAdding = false;
  var _isPuttingAway = false;
  var _isDeletingSelected = false;
  String _groupBy = 'Status'; // 'Status', 'Category', 'Storage', 'Recipe'
  String _searchQuery = '';

  @override
  void dispose() {
    _itemController.dispose();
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
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(_shoppingErrorMessage(e, t))));
        }
      } finally {
        if (mounted) setState(() => _isDeletingSelected = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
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
          ),
        ),
      ),
      data: (items) {
        final tripEstimate = ref
            .watch(shoppingTripPriceEstimateProvider)
            .asData
            ?.value;
        final estimateItems =
            tripEstimate?.items ?? const <ShoppingItemPriceEstimate>[];
        final priceEstimateByItemId = {
          for (final estimate in estimateItems) estimate.itemId: estimate,
        };
        final filteredItems = _searchQuery.isEmpty
            ? items
            : items
                  .where(
                    (item) => item.name.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ),
                  )
                  .toList();

        final unchecked = filteredItems
            .where((item) => !item.isChecked)
            .toList();
        final checked = filteredItems.where((item) => item.isChecked).toList();

        return ListView(
          primary: widget.primary,
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.md,
            AppSpacing.screenPadding,
            FloatingNavBar.totalHeight(context),
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: AppSearchBar(
                    controller: _searchController,
                    hintText: t.searchTitle,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    onClear: () => setState(() => _searchQuery = ''),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                if (isSelectionMode) ...[
                  TextButton(
                    onPressed: _isDeletingSelected
                        ? null
                        : () {
                            ref
                                .read(
                                  selectedShoppingItemIdsProvider.notifier,
                                )
                                .state = {};
                          },
                    child: Text(t.cancel),
                  ),
                  SleraIconButton.tonal(
                    icon: CupertinoIcons.paperplane_fill,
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
                  SleraIconButton.tonal(
                    icon: CupertinoIcons.trash,
                    iconColor: AppColors.error,
                    tooltip: t.delete,
                    onPressed: _isDeletingSelected ? null : _deleteSelected,
                  ),
                ] else ...[
                  SleraIconButton.tonal(
                    icon: CupertinoIcons.paperplane_fill,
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
                                estimatedCost: tripEstimate?.totalEstimated,
                                currency: tripEstimate?.currency ?? '\$',
                              ),
                            );
                          },
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  SleraFilterChip(
                    label: t.shoppingToBuy,
                    icon: CupertinoIcons.checkmark_alt_circle,
                    selected: _groupBy == 'Status',
                    onSelected: () => setState(() => _groupBy = 'Status'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  SleraFilterChip(
                    label: t.pantryGroupCategory,
                    icon: CupertinoIcons.square_grid_2x2,
                    selected: _groupBy == 'Category',
                    onSelected: () => setState(() => _groupBy = 'Category'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  SleraFilterChip(
                    label: t.pantryGroupStorage,
                    icon: CupertinoIcons.archivebox,
                    selected: _groupBy == 'Storage',
                    onSelected: () => setState(() => _groupBy = 'Storage'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  SleraFilterChip(
                    label: t.plan,
                    icon: CupertinoIcons.calendar,
                    selected: _groupBy == 'Recipe',
                    onSelected: () => setState(() => _groupBy = 'Recipe'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            KitchenQuickAddCard(
              title: t.shoppingQuickAddTitle,
              primaryController: _itemController,
              primaryHint: t.pantrySmartAddHint,
              isAdding: _isAdding,
              buttonLabel: t.shoppingAddItem,
              buttonIcon: CupertinoIcons.cart_badge_plus,
              onAdd: _addItem,
              onVoiceInput: () => unawaited(_addFromVoice(t)),
              voiceTooltip: t.voiceItemTitle,
            ),
            const SizedBox(height: AppSpacing.md),
            if (items.isEmpty)
              AppEmptyState(
                icon: CupertinoIcons.cart,
                title: t.shoppingEmptyTitle,
                message: t.shoppingEmptyMessage,
                isFullPage: true,
                action: FilledButton.icon(
                  onPressed: () =>
                      ref.read(shoppingListControllerProvider).seedEssentials(),
                  icon: const Icon(CupertinoIcons.sparkles),
                  label: Text(t.shoppingAddEssentials),
                ),
              )
            else ...[
              ShoppingSummaryCard(items: items),
              const SizedBox(height: AppSpacing.lg),
              if (_groupBy == 'Status') ...[
                if (unchecked.isNotEmpty) ...[
                  _ShoppingSection(
                    title: t.shoppingToBuy,
                    childCount: unchecked.length,
                    itemBuilder: (context, index) {
                      final item = unchecked[index];
                      return _ShoppingItemTile(
                        item: item,
                        priceEstimate: priceEstimateByItemId[item.id],
                        isSelected: selectedIds.contains(item.id),
                        selectionMode: isSelectionMode,
                        onSelectionChanged: (v) => _toggleSelection(item.id),
                        onLongPress: () => _toggleSelection(item.id),
                      );
                    },
                  ),
                ],
                if (checked.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _ShoppingSection(
                    title: t.shoppingDone,
                    initiallyExpanded: true,
                    childCount: checked.length,
                    trailing: TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: _isPuttingAway ? null : () => _clearBought(t),
                      icon: _isPuttingAway
                          ? const AppleLoadingIndicator(size: 16)
                          : const Icon(
                              CupertinoIcons.tray_arrow_down,
                              size: 16,
                            ),
                      label: Text(
                        t.shoppingPutAwayBought,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    itemBuilder: (context, index) {
                      final item = checked[index];
                      return _ShoppingItemTile(
                        item: item,
                        priceEstimate: priceEstimateByItemId[item.id],
                        isSelected: selectedIds.contains(item.id),
                        selectionMode: isSelectionMode,
                        onSelectionChanged: (v) => _toggleSelection(item.id),
                        onLongPress: () => _toggleSelection(item.id),
                      );
                    },
                  ),
                ],
              ] else ...[
                for (final group in _getGroups(filteredItems))
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: _ShoppingSection(
                      title: getLabel(group.key),
                      childCount: group.value.length,
                      itemBuilder: (context, index) {
                        final item = group.value[index];
                        return _ShoppingItemTile(
                          item: item,
                          priceEstimate: priceEstimateByItemId[item.id],
                          isSelected: selectedIds.contains(item.id),
                          selectionMode: isSelectionMode,
                          onSelectionChanged: (v) => _toggleSelection(item.id),
                          onLongPress: () => _toggleSelection(item.id),
                        );
                      },
                    ),
                  ),
              ],
            ],
          ],
        );
      },
    );
  }

  Future<void> _addItem() async {
    if (_isAdding) return;
    final t = AppLocalizations.of(context)!;
    final input = _itemController.text.trim();
    if (input.isEmpty) return;

    setState(() => _isAdding = true);
    try {
      final parsed = UnitConverter.parseSmart(input);
      await ref
          .read(shoppingListControllerProvider)
          .addItem(
            name: parsed.name.toLowerCase(),
            quantity: parsed.unit.isNotEmpty
                ? '${parsed.quantity == parsed.quantity.toInt() ? parsed.quantity.toInt() : parsed.quantity} ${parsed.unit}'
                : '${parsed.quantity == parsed.quantity.toInt() ? parsed.quantity.toInt() : parsed.quantity}',
          );
      if (mounted) {
        _itemController.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_shoppingErrorMessage(e, t)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  Future<void> _addFromVoice(AppLocalizations t) async {
    if (_isAdding) return;
    final locale = ref.read(localeProvider);
    final transcript = await VoiceItemCaptureSheet.show(
      context: context,
      languageCode: locale.languageCode,
    );
    if (!mounted || transcript == null || transcript.trim().isEmpty) return;

    final parsedBatch = UnitConverter.parseSmartBatch(transcript);
    final itemsToReview = parsedBatch.isNotEmpty
        ? parsedBatch
        : [UnitConverter.parseSmart(transcript)];

    final reviewedItems = await VoiceItemBatchReviewSheet.show(
      context: context,
      title: t.shoppingQuickAddTitle,
      items: [
        for (final parsed in itemsToReview)
          UnifiedItemData(
            name: parsed.name,
            quantity: parsed.quantity,
            unit: parsed.unit,
            price: parsed.price,
            isRemove: parsed.isRemove,
          ),
      ],
      source: 'voice',
    );
    if (!mounted || reviewedItems == null) return;
    await _addReviewedShoppingItems(reviewedItems, t);
  }

  Future<void> _addReviewedShoppingItems(
    List<UnifiedItemData> items,
    AppLocalizations t,
  ) async {
    if (_isAdding) return;
    final validItems = items
        .where((item) => item.name.trim().isNotEmpty)
        .toList(growable: false);
    if (validItems.isEmpty) return;

    setState(() => _isAdding = true);
    try {
      final controller = ref.read(shoppingListControllerProvider);
      final currentItems = ref.read(shoppingListProvider).value ?? [];
      await controller.applyReviewedShoppingItems(
        reviewedItems: validItems,
        currentItems: currentItems,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_shoppingErrorMessage(e, t)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  Future<void> _clearBought(AppLocalizations t) async {
    if (_isPuttingAway) return;
    setState(() => _isPuttingAway = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final added = await ref
          .read(shoppingListControllerProvider)
          .clearBoughtItemsToPantry();
      if (!mounted) return;
      final message = added.keptForRetry > 0
          ? t.shoppingBoughtPartiallyClearedToPantry(
              added.addedToPantry,
              added.keptForRetry,
            )
          : t.shoppingBoughtClearedToPantry(added.addedToPantry);
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(_shoppingErrorMessage(e, t))),
      );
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

class _ShoppingBadge extends StatelessWidget {
  const _ShoppingBadge({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _ShoppingSection extends StatefulWidget {
  const _ShoppingSection({
    required this.title,
    required this.childCount,
    required this.itemBuilder,
    this.trailing,
    this.initiallyExpanded = true,
  });

  final String title;
  final int childCount;
  final IndexedWidgetBuilder itemBuilder;
  final Widget? trailing;
  final bool initiallyExpanded;

  @override
  State<_ShoppingSection> createState() => _ShoppingSectionState();
}

class _ShoppingSectionState extends State<_ShoppingSection> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                Icon(
                  _isExpanded
                      ? CupertinoIcons.chevron_down
                      : CupertinoIcons.chevron_right,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    widget.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                if (widget.trailing != null) widget.trailing!,
                if (!_isExpanded && widget.childCount > 0)
                  Container(
                    margin: const EdgeInsets.only(left: AppSpacing.sm),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer.withValues(
                        alpha: 0.5,
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                    ),
                    child: Text(
                      '${widget.childCount}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (_isExpanded)
          for (var i = 0; i < widget.childCount; i++)
            widget.itemBuilder(context, i),
      ],
    );
  }
}

class _ShoppingItemTile extends ConsumerStatefulWidget {
  const _ShoppingItemTile({
    required this.item,
    this.priceEstimate,
    this.isSelected = false,
    this.selectionMode = false,
    this.onSelectionChanged,
    this.onLongPress,
  });

  final ShoppingListItem item;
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

  @override
  void didUpdateWidget(_ShoppingItemTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.isChecked != widget.item.isChecked) {
      _optimisticChecked = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isChecked = _optimisticChecked ?? item.isChecked;
    final t = AppLocalizations.of(context)!;
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();
    final languageCode = Localizations.localeOf(context).languageCode;
    final statusColor = isChecked ? AppColors.success : AppColors.warning;

    final estimatedPrice = widget.priceEstimate?.estimatedPrice ?? 0;
    final estimatedCurrency = widget.priceEstimate?.currency ?? 'IDR';
    final double basePrice = item.price != null && item.price! > 0
        ? item.price!
        : (estimatedPrice > 0 ? estimatedPrice.toDouble() : 0.0);
    final String baseCurrency = item.price != null && item.price! > 0
        ? item.currency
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
        'Fridge' => t.storageFridge,
        'Dry' => t.storageDry,
        _ => t.categoryOther,
      };
    }

    final String? attributionLabel;
    final IconData? attributionIcon;
    if (item.isChecked &&
        item.boughtByName != null &&
        item.boughtByName!.isNotEmpty) {
      attributionLabel = 'Bought by ${item.boughtByName}';
      attributionIcon = CupertinoIcons.bag_fill;
    } else if (item.addedByName != null && item.addedByName!.isNotEmpty) {
      attributionLabel = 'Added by ${item.addedByName}';
      attributionIcon = CupertinoIcons.person_crop_circle;
    } else {
      attributionLabel = null;
      attributionIcon = null;
    }

    return InkWell(
      onLongPress: widget.onLongPress,
      onTap: widget.selectionMode
          ? () => widget.onSelectionChanged?.call(!widget.isSelected)
          : () => _showOptions(context, ref, t),
      child: IngredientStatusCard(
        title: item.name.capitalizeAll(),
        subtitle: [
          if (quantityLabel.isNotEmpty) quantityLabel,
          if (recipeCoverageSubtitle.isNotEmpty) recipeCoverageSubtitle,
          getLabel(item.category),
        ].join(' - '),
        icon: isChecked
            ? CupertinoIcons.check_mark_circled
            : CupertinoIcons.cart,
        statusLabel: isChecked
            ? t.shoppingStatusBought
            : t.shoppingStatusToBuy,
        statusColor: statusColor,
        priceLabel: priceLabel,
        attributionLabel: attributionLabel,
        attributionIcon: attributionIcon,
        titleDecoration: isChecked ? TextDecoration.lineThrough : null,
        onTap: widget.selectionMode
            ? () => widget.onSelectionChanged?.call(!widget.isSelected)
            : () => _showOptions(context, ref, t),
        badge: _buildBadge(context, ref, t, item),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.selectionMode)
              Checkbox(value: widget.isSelected, onChanged: widget.onSelectionChanged)
            else
              Transform.scale(
                scale: 1.2,
                child: Checkbox.adaptive(
                  value: isChecked,
                  onChanged: (value) =>
                      _toggle(context, t, value ?? false),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    AppLocalizations t,
    bool isChecked,
  ) async {
    HapticFeedback.selectionClick();
    setState(() => _optimisticChecked = isChecked);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final addedToPantry = await ref
          .read(shoppingListControllerProvider)
          .toggleItem(widget.item.id, isChecked);
      if (!context.mounted || !addedToPantry) return;
      messenger.showSnackBar(
        SnackBar(content: Text(t.shoppingBoughtAddedToPantry(widget.item.name))),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _optimisticChecked = null);
      }
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(_shoppingErrorMessage(e, t))),
      );
    }
  }

  void _showOptions(BuildContext context, WidgetRef ref, AppLocalizations t) {
    final item = widget.item;
    final isChecked = _optimisticChecked ?? item.isChecked;
    AppBottomSheet.show<void>(
      context: context,
      title: t.menu,
      useNavbarPadding: true,
      child: Builder(
        builder: (menuContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item.needsMapping)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  CupertinoIcons.sparkles,
                ),
                title: Text(
                  t.shoppingMapToGenericIngredient,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onTap: () {
                  Navigator.of(menuContext).pop();
                  _showProductMappingSheet(context, ref, t);
                },
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(CupertinoIcons.paperplane_fill),
              title: Text(t.sendToChatAction, style: AppTypography.labelMedium),
              onTap: () {
                Navigator.of(menuContext).pop();
                ShareToChatSheet.show(
                  context,
                  content: ShareableShoppingListContent(
                    title: item.name,
                    items: [
                      item.quantity.isNotEmpty
                          ? '${item.quantity} ${item.name}'
                          : item.name
                    ],
                  ),
                );
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(CupertinoIcons.pencil),
              title: Text(t.edit, style: AppTypography.labelMedium),
              onTap: () {
                Navigator.of(menuContext).pop();
                _showManualEditSheet(context, ref, t);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                isChecked
                    ? CupertinoIcons.circle
                    : CupertinoIcons.check_mark_circled,
              ),
              title: Text(
                isChecked ? t.shoppingStatusToBuy : t.shoppingStatusBought,
                style: AppTypography.labelMedium,
              ),
              onTap: () async {
                Navigator.of(menuContext).pop();
                await _toggle(context, t, !isChecked);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                CupertinoIcons.delete,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                t.delete,
                style: AppTypography.labelMedium.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.of(menuContext).pop(); // Dismiss options immediately
                try {
                  await ref
                      .read(shoppingListControllerProvider)
                      .deleteItem(item.id);
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(_shoppingErrorMessage(e, t))),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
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
      unitOptions: const [
        'g',
        'kg',
        'ml',
        'l',
        'pcs',
        'tbsp',
        'tsp',
        'cup',
        'lb',
        'oz',
        'pt',
        'qt',
        'gal',
        'pinch',
        'dash',
        'handful',
        'clove',
        'bunch',
        'pack',
        'bag',
        'sack',
        'sachet',
        'pouch',
        'carton',
        'box',
        'bulb',
        'head',
        'dozen',
        'can',
        'jar',
        'bottle',
        'slice',
        'butir',
        'siung',
        'ikat',
        'bungkus',
        'potong',
        'kaleng',
        'botol',
        'cubit',
        'genggam',
      ],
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

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(shoppingListControllerProvider).updateItem(updated);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(_shoppingErrorMessage(e, t))),
      );
    }
  }

  Widget? _buildBadge(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
    ShoppingListItem item,
  ) {
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final name = item.name.toLowerCase();

    if (item.recipeTitle == 'Auto-Staple Restock') {
      return const _ShoppingBadge(
        label: 'Auto-Staple',
        color: AppColors.primary,
        icon: CupertinoIcons.repeat,
      );
    }

    if (item.needsMapping) {
      return _ShoppingBadge(
        label: t.shoppingNeedsMapping,
        color: Theme.of(context).colorScheme.secondary,
        icon: CupertinoIcons.sparkles,
      );
    }

    if (item.warning == 'pantry_sync_failed') {
      return _ShoppingBadge(
        label: t.shoppingPutAwayFailedBadge,
        color: Theme.of(context).colorScheme.error,
        icon: CupertinoIcons.arrow_clockwise_circle_fill,
      );
    }

    final warning = item.warning;
    if (warning != null && warning.isNotEmpty) {
      if (warning.startsWith('shopping_recommendation:')) {
        return _ShoppingBadge(
          label: warning.substring('shopping_recommendation:'.length),
          color: Theme.of(context).colorScheme.primary,
          icon: CupertinoIcons.sparkles,
        );
      }
      return _ShoppingBadge(
        label: warning,
        color: Theme.of(context).colorScheme.error,
        icon: CupertinoIcons.exclamationmark_triangle_fill,
      );
    }

    // Check for allergens
    for (final allergy in personalization.allergies) {
      if (AllergenDictionary.matchesAllergy(allergy, name)) {
        return _ShoppingBadge(
          label: t.shoppingAllergenWarning(allergy),
          color: Theme.of(context).colorScheme.error,
          icon: CupertinoIcons.exclamationmark_triangle_fill,
        );
      }
    }

    // Check for essentials (based on cuisine)
    for (final cuisine in personalization.cuisinePreferences) {
      if (cuisine == 'Indonesian' &&
          (name.contains('rice') ||
              name.contains('shallot') ||
              name.contains('chili'))) {
        return _ShoppingBadge(
          label: t.shoppingPersonalizedEssential,
          color: Theme.of(context).colorScheme.primary,
          icon: CupertinoIcons.sparkles,
        );
      }
    }

    return null;
  }
}

// Extracted sub-widgets (ShoppingSummaryCard, ProductMappingSheet, formatShoppingCurrency)
// are imported from subwidgets/shopping_summary_card.dart and subwidgets/shopping_product_mapping_sheet.dart




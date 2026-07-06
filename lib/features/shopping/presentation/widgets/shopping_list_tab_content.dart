import 'dart:async';

import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:intl/intl.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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
import '../../../../shared/widgets/inputs/unified_item_sheet.dart';
import '../../../../shared/widgets/inputs/voice_item_capture_sheet.dart';
import '../../../../shared/widgets/inputs/voice_item_batch_review_sheet.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/ads/banner_ad_widget.dart';
import '../../../../shared/widgets/list_items/ingredient_status_card.dart';
import '../../domain/entities/regional_price_index.dart';
import '../../domain/services/ingredient_lookup_service.dart';
import '../../domain/services/price_trust_summary.dart';
import '../../domain/entities/shopping_item.dart';
import '../providers/shopping_list_provider.dart';
import '../providers/shopping_price_estimate_provider.dart';
import '../providers/shopping_selection_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';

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
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.delete),
        content: Text(t.deleteSelectedItemsConfirmation(selected.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            child: Text(t.delete),
          ),
        ],
      ),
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
                  child: SearchBar(
                    controller: _searchController,
                    hintText: t.searchTitle,
                    leading: Icon(
                      CupertinoIcons.search,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    elevation: const WidgetStatePropertyAll(0),
                    onChanged: (value) => setState(() => _searchQuery = value),
                    trailing: [
                      if (_searchQuery.isNotEmpty)
                        IconButton(
                          icon: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        ),
                    ],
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
                                    .state =
                                {};
                          },
                    child: Text(t.cancel),
                  ),
                  IconButton(
                    icon: const Icon(
                      CupertinoIcons.trash,
                      color: AppColors.error,
                    ),
                    onPressed: _isDeletingSelected ? null : _deleteSelected,
                  ),
                ] else
                  PopupMenuButton<String>(
                    initialValue: _groupBy,
                    icon: Icon(
                      CupertinoIcons.slider_horizontal_3,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    tooltip: t.pantryGroupBy,
                    onSelected: (v) => setState(() => _groupBy = v),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'Category',
                        child: Text(t.pantryGroupCategory),
                      ),
                      PopupMenuItem(
                        value: 'Storage',
                        child: Text(t.pantryGroupStorage),
                      ),
                      PopupMenuItem(
                        value: 'Status',
                        child: Text(t.pantryGroupStatus),
                      ),
                      PopupMenuItem(value: 'Recipe', child: Text(t.plan)),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (!isSelectionMode)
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
              _ShoppingSummary(items: items),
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
            const BannerAdWidget(),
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
            isRemove: parsed.isRemove,
          ),
      ],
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

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.icon,
    required this.count,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 4),
          Text(
            count.toString(),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SummaryVerticalDivider extends StatelessWidget {
  const _SummaryVerticalDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      color: Theme.of(context).colorScheme.outlineVariant,
    );
  }
}

class _ShoppingItemTile extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();
    final languageCode = Localizations.localeOf(context).languageCode;
    final statusColor = item.isChecked ? AppColors.success : AppColors.warning;

    final estimatedPrice = priceEstimate?.estimatedPrice ?? 0;
    final estimatedCurrency = priceEstimate?.currency ?? 'IDR';
    final double basePrice = item.price != null && item.price! > 0
        ? item.price!
        : (estimatedPrice > 0 ? estimatedPrice.toDouble() : 0.0);
    final String baseCurrency = item.price != null && item.price! > 0
        ? item.currency
        : estimatedCurrency;

    final String? priceLabel;
    if (basePrice > 0) {
      priceLabel = _formatShoppingCurrency(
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

    return InkWell(
      onLongPress: onLongPress,
      onTap: selectionMode
          ? () => onSelectionChanged?.call(!isSelected)
          : () => _showOptions(context, ref, t),
      child: IngredientStatusCard(
        title: item.name.capitalizeAll(),
        subtitle: [
          if (quantityLabel.isNotEmpty) quantityLabel,
          if (recipeCoverageSubtitle.isNotEmpty) recipeCoverageSubtitle,
          getLabel(item.category),
        ].join(' - '),
        icon: item.isChecked
            ? CupertinoIcons.check_mark_circled
            : CupertinoIcons.cart,
        statusLabel: item.isChecked
            ? t.shoppingStatusBought
            : t.shoppingStatusToBuy,
        statusColor: statusColor,
        priceLabel: priceLabel,
        titleDecoration: item.isChecked ? TextDecoration.lineThrough : null,
        onTap: selectionMode
            ? () => onSelectionChanged?.call(!isSelected)
            : () => _showOptions(context, ref, t),
        badge: _buildBadge(context, ref, t, item),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selectionMode)
              Checkbox(value: isSelected, onChanged: onSelectionChanged)
            else
              Transform.scale(
                scale: 1.2,
                child: Checkbox.adaptive(
                  value: item.isChecked,
                  onChanged: (value) =>
                      _toggle(context, ref, t, value ?? false),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
    bool isChecked,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final addedToPantry = await ref
          .read(shoppingListControllerProvider)
          .toggleItem(item.id, isChecked);
      if (!context.mounted || !addedToPantry) return;
      messenger.showSnackBar(
        SnackBar(content: Text(t.shoppingBoughtAddedToPantry(item.name))),
      );
    } catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(_shoppingErrorMessage(e, t))),
      );
    }
  }

  void _showOptions(BuildContext context, WidgetRef ref, AppLocalizations t) {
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
                leading: const Icon(
                  CupertinoIcons.sparkles,
                  color: AppColors.secondary,
                ),
                title: Text(
                  t.shoppingMapToGenericIngredient,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.secondary,
                  ),
                ),
                onTap: () {
                  Navigator.of(menuContext).pop();
                  _showProductMappingSheet(context, ref, t);
                },
              ),
            ListTile(
              leading: const Icon(CupertinoIcons.pencil),
              title: Text(t.edit, style: AppTypography.labelMedium),
              onTap: () {
                Navigator.of(menuContext).pop();
                _showManualEditSheet(context, ref, t);
              },
            ),
            ListTile(
              leading: Icon(
                item.isChecked
                    ? CupertinoIcons.circle
                    : CupertinoIcons.check_mark_circled,
              ),
              title: Text(
                item.isChecked ? t.shoppingStatusToBuy : t.shoppingStatusBought,
                style: AppTypography.labelMedium,
              ),
              onTap: () async {
                Navigator.of(menuContext).pop();
                await _toggle(context, ref, t, !item.isChecked);
              },
            ),
            ListTile(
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
      child: _ProductMappingSheet(item: item),
    );
  }

  void _showManualEditSheet(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
  ) async {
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

class _ShoppingSummary extends ConsumerWidget {
  const _ShoppingSummary({required this.items});

  final List<ShoppingListItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remaining = items.where((item) => !item.isChecked).length;
    final done = items.length - remaining;
    final totalPrice = items.fold<double>(0, (double sum, item) {
      final qty = item.quantityValue > 0 ? item.quantityValue : 1.0;
      return sum + ((item.price ?? 0) * qty);
    });
    final tripEstimateAsync = ref.watch(shoppingTripPriceEstimateProvider);

    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final personalization = ref.watch(personalizationProvider).value;
    final formattedTotalPrice = _formatShoppingCurrency(
      totalPrice,
      items.firstOrNull?.currency ?? '',
      personalization ?? UserPersonalization.empty(),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _SummaryStat(
                icon: CupertinoIcons.bag,
                count: items.length,
                label: t.shopping,
                color: theme.colorScheme.primary,
              ),
              const _SummaryVerticalDivider(),
              _SummaryStat(
                icon: CupertinoIcons.cart,
                count: remaining,
                label: t.shoppingStatusToBuy,
                color: AppColors.warning,
              ),
              const _SummaryVerticalDivider(),
              _SummaryStat(
                icon: CupertinoIcons.check_mark_circled,
                count: done,
                label: t.shoppingStatusBought,
                color: AppColors.success,
              ),
            ],
          ),
          if (totalPrice > 0 ||
              (tripEstimateAsync.asData?.value.estimatedItemCount ?? 0) >
                  0) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.md),
            if (totalPrice > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    t.totalPrice,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    formattedTotalPrice,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ],
            tripEstimateAsync.maybeWhen(
              data: (estimate) {
                final inferredItemCount =
                    estimate.indexedItemCount + estimate.generatedItemCount;
                if (inferredItemCount == 0) {
                  return const SizedBox.shrink();
                }
                final label =
                    estimate.indexedItemCount == 0 &&
                        estimate.generatedItemCount > 0
                    ? t.shoppingGeneratedNationalEstimate
                    : estimate.storeType == 'unknown'
                    ? t.shoppingRegionalEstimate
                    : t.shoppingPreferredStoreEstimate;
                final trustSummary = PriceTrustSummary.fromShoppingTrip(
                  estimate,
                );
                final trustLine = t.shoppingPriceTrustLine(
                  trustSummary.generatedCount,
                  trustSummary.indexedCount,
                  trustSummary.missingCount,
                  _shoppingPriceTrustScope(estimate),
                  trustSummary.userConfirmedCount,
                );
                final minLabel = _formatShoppingCurrency(
                  estimate.totalMin,
                  estimate.currency,
                  personalization ?? UserPersonalization.empty(),
                );
                final maxLabel = _formatShoppingCurrency(
                  estimate.totalMax,
                  estimate.currency,
                  personalization ?? UserPersonalization.empty(),
                );
                final range = '$minLabel - $maxLabel';
                return Padding(
                  padding: EdgeInsets.only(
                    top: totalPrice > 0 ? AppSpacing.sm : 0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                Text(
                                  '$inferredItemCount '
                                  '${t.shoppingEstimatedPriceCoverage}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                Text(
                                  trustLine,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  _formatShoppingCurrency(
                                    estimate.totalEstimated,
                                    estimate.currency,
                                    personalization ??
                                        UserPersonalization.empty(),
                                  ),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                  textAlign: TextAlign.right,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${t.shoppingEstimatedRange}: $range',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  textAlign: TextAlign.right,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (estimate.hasBudgetWarning) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.exclamationmark_triangle,
                              size: 14,
                              color: theme.colorScheme.tertiary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                t.shoppingBudgetWatch,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.tertiary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProductMappingSheet extends ConsumerStatefulWidget {
  const _ProductMappingSheet({required this.item});
  final ShoppingListItem item;

  @override
  ConsumerState<_ProductMappingSheet> createState() =>
      _ProductMappingSheetState();
}

class _ProductMappingSheetState extends ConsumerState<_ProductMappingSheet> {
  late final TextEditingController _searchController;
  late Future<List<IngredientLookupResult>> _lookupFuture;
  Timer? _searchDebounce;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.item.name);
    _lookupFuture = _searchIngredients(widget.item.name);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return FutureBuilder<List<IngredientLookupResult>>(
      future: _lookupFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 200,
            child: Center(child: AppleLoadingIndicator()),
          );
        }

        final ingredients = snapshot.data ?? const <IngredientLookupResult>[];

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                t.resolveMappingMessage(widget.item.name.capitalizeAll()),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: SearchBar(
                controller: _searchController,
                leading: const Icon(CupertinoIcons.search, size: 18),
                hintText: t.searchTitle,
                onChanged: _onSearchChanged,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(),
            if (ingredients.isEmpty)
              SizedBox(
                height: 160,
                child: Center(
                  child: Text(
                    t.noIngredientsSeededYet,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ingredients.length,
                  itemBuilder: (context, idx) {
                    final ingredient = ingredients[idx];
                    final category = ingredient.category;

                    return ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer.withValues(
                            alpha: 0.2,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          category == 'Protein'
                              ? CupertinoIcons.sparkles
                              : CupertinoIcons.tag,
                          color: theme.colorScheme.primary,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        ingredient.displayName,
                        style: AppTypography.labelMedium,
                      ),
                      subtitle: Text(category, style: AppTypography.caption1),
                      onTap: _isSubmitting
                          ? null
                          : () => _mapItem(ingredient.id),
                    );
                  },
                ),
              ),
            const SizedBox(height: AppSpacing.huge),
          ],
        );
      },
    );
  }

  Future<List<IngredientLookupResult>> _searchIngredients(String query) {
    return IngredientLookupService(
      FirebaseFirestore.instance,
    ).search(query: query);
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() {
        _lookupFuture = _searchIngredients(value);
      });
    });
  }

  Future<void> _mapItem(String ingredientId) async {
    setState(() => _isSubmitting = true);
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context)!;
    try {
      await ref
          .read(shoppingListControllerProvider)
          .resolveMapping(item: widget.item, ingredientId: ingredientId);
      if (mounted) {
        Navigator.pop(context); // Close the sheet
        messenger.showSnackBar(
          SnackBar(
            content: Text(t.resolveMappingSuccess),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(t.resolveMappingError(e.toString())),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}

String _formatShoppingCurrency(
  num amount,
  String currency,
  UserPersonalization personalization,
) {
  final resolvedCurrency = currency.trim().isNotEmpty
      ? currency.trim().toUpperCase()
      : personalization.currency.trim().toUpperCase();
  final userCurrency = personalization.currency.trim().toUpperCase();
  if (resolvedCurrency.isEmpty || resolvedCurrency == userCurrency) {
    return personalization.currencyFormat.format(amount);
  }
  final symbol = resolvedCurrency == 'IDR'
      ? 'Rp'
      : (resolvedCurrency == 'USD' ? '\$' : resolvedCurrency);
  return NumberFormat.currency(
    symbol: symbol == resolvedCurrency ? '$symbol ' : symbol,
    decimalDigits: amount % 1 == 0 ? 0 : 2,
    locale: resolvedCurrency == 'IDR' ? 'id_ID' : 'en_US',
  ).format(amount);
}

String _shoppingPriceTrustScope(ShoppingTripPriceEstimate estimate) {
  final city = estimate.city?.trim() ?? '';
  final region = estimate.region.trim();
  final currency = estimate.currency.trim().toUpperCase();
  final parts = [
    if (city.isNotEmpty) city,
    if (region.isNotEmpty) region,
    if (currency.isNotEmpty) currency,
  ];
  return parts.isEmpty ? 'local kitchen' : parts.join(' · ');
}

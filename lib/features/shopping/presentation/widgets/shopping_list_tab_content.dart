import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_state_panel.dart';
import '../../../../shared/widgets/inputs/kitchen_quick_add_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/list_items/ingredient_status_card.dart';
import '../providers/shopping_list_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';

class ShoppingListTabContent extends ConsumerStatefulWidget {
  const ShoppingListTabContent({super.key});

  static void showAddSheet(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.46,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            MediaQuery.viewInsetsOf(sheetContext).bottom +
                AppSpacing.lg +
                MediaQuery.paddingOf(sheetContext).bottom,
          ),
          child: _ShoppingAddSheetBody(
            title: t.shoppingQuickAddTitle,
            itemHint: t.shoppingItemHint,
            quantityHint: t.shoppingQuantityHint,
            buttonLabel: t.shoppingAddItem,
          ),
        ),
      ),
    );
  }

  @override
  ConsumerState<ShoppingListTabContent> createState() =>
      _ShoppingListTabContentState();
}

class _ShoppingListTabContentState
    extends ConsumerState<ShoppingListTabContent> {
  final _itemController = TextEditingController();
  final _quantityController = TextEditingController();
  final _searchController = TextEditingController();
  var _isAdding = false;
  String _groupBy = 'Status'; // 'Status', 'Category', 'Storage'
  String _searchQuery = '';

  @override
  void dispose() {
    _itemController.dispose();
    _quantityController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final itemsAsync = ref.watch(shoppingListProvider);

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

    return itemsAsync.when(
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AppStatePanel.error(
            title: t.errorSomethingWentWrong,
            message: error.toString(),
          ),
        ),
      ),
      data: (items) {
        final filteredItems = _searchQuery.isEmpty
            ? items
            : items
                .where((item) =>
                    item.name.toLowerCase().contains(_searchQuery.toLowerCase()))
                .toList();

        final unchecked =
            filteredItems.where((item) => !item.isChecked).toList();
        final checked = filteredItems.where((item) => item.isChecked).toList();

        return ListView(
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
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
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
                        value: 'Category', child: Text(t.pantryGroupCategory)),
                    PopupMenuItem(
                        value: 'Storage', child: Text(t.pantryGroupStorage)),
                    PopupMenuItem(value: 'Status', child: Text(t.pantryGroupStatus)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            KitchenQuickAddCard(
              title: t.shoppingQuickAddTitle,
              primaryController: _itemController,
              primaryHint: t.shoppingItemHint,
              secondaryController: _quantityController,
              secondaryHint: t.shoppingQuantityHint,
              isAdding: _isAdding,
              buttonLabel: t.shoppingAddItem,
              buttonIcon: CupertinoIcons.cart_badge_plus,
              onAdd: _addItem,
            ),
            const SizedBox(height: AppSpacing.md),
            if (items.isEmpty)
              AppStatePanel(
                icon: CupertinoIcons.cart,
                title: t.shoppingEmptyTitle,
                message: t.shoppingEmptyMessage,
                compact: false,
                action: FilledButton.icon(
                  onPressed: () =>
                      ref.read(shoppingListControllerProvider).seedEssentials(),
                  icon: const Icon(CupertinoIcons.sparkles),
                  label: Text(t.shoppingAddEssentials),
                ),
              )
            else ...[
              _ShoppingSummary(items: items),
              const SizedBox(height: AppSpacing.md),
              if (_groupBy == 'Status') ...[
                if (unchecked.isNotEmpty) ...[
                  Text(
                    t.shoppingToBuy,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ...unchecked.map((item) => _ShoppingItemTile(item: item)),
                ],
                if (checked.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.shoppingDone,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _clearBought(t),
                        icon: const Icon(CupertinoIcons.tray_arrow_down),
                        label: Text(t.shoppingPutAwayBought),
                      ),
                    ],
                  ),
                  Text(
                    t.shoppingPutAwayHint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ...checked.map((item) => _ShoppingItemTile(item: item)),
                ],
              ] else ...[
                for (final group in _getGroups(filteredItems))
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(getLabel(group.key),
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.sm),
                        ...group.value
                            .map((item) => _ShoppingItemTile(item: item)),
                      ],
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
    setState(() => _isAdding = true);
    try {
      await ref
          .read(shoppingListControllerProvider)
          .addItem(
            name: _itemController.text,
            quantity: _quantityController.text,
          );
      if (mounted) {
        _itemController.clear();
        _quantityController.clear();
      }
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  Future<void> _clearBought(AppLocalizations t) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final added = await ref
          .read(shoppingListControllerProvider)
          .clearBoughtItemsToPantry();
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(t.shoppingBoughtClearedToPantry(added))),
      );
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(t.errorSomethingWentWrong)),
      );
    }
  }

  List<MapEntry<String, List<ShoppingListItem>>> _getGroups(
      List<ShoppingListItem> items) {
    final groups = <String, List<ShoppingListItem>>{};
    for (final item in items) {
      final key = _groupBy == 'Category' ? item.category : item.storageType;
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

class _ShoppingSummary extends StatelessWidget {
  const _ShoppingSummary({required this.items});

  final List<ShoppingListItem> items;

  @override
  Widget build(BuildContext context) {
    final remaining = items.where((item) => !item.isChecked).length;
    final done = items.length - remaining;
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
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
  const _ShoppingItemTile({required this.item});

  final ShoppingListItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final statusColor = item.isChecked ? AppColors.success : AppColors.warning;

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

    return IngredientStatusCard(
      title: item.name,
      subtitle: [
        if (item.quantity.isNotEmpty) item.quantity,
        getLabel(item.category),
      ].join(' - '),
      icon: item.isChecked
          ? CupertinoIcons.check_mark_circled
          : CupertinoIcons.cart,
      statusLabel: item.isChecked
          ? t.shoppingStatusBought
          : t.shoppingStatusToBuy,
      statusColor: statusColor,
      titleDecoration: item.isChecked ? TextDecoration.lineThrough : null,
      onTap: () => _showOptions(context, ref, t),
      badge: _buildBadge(context, ref, t, item),
      trailing: Transform.scale(
        scale: 1.2,
        child: Checkbox.adaptive(
          value: item.isChecked,
          onChanged: (value) => _toggle(context, ref, t, value ?? false),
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
    } catch (_) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(t.errorSomethingWentWrong)),
      );
    }
  }

  void _showOptions(BuildContext context, WidgetRef ref, AppLocalizations t) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom:
                MediaQuery.viewInsetsOf(sheetContext).bottom +
                AppSpacing.lg +
                MediaQuery.paddingOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(CupertinoIcons.pencil),
                title: Text(t.editRecipe.split(' ').first),
                onTap: () {
                  Navigator.of(sheetContext).pop();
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
                  item.isChecked
                      ? t.shoppingStatusToBuy
                      : t.shoppingStatusBought,
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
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
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () async {
                  final navigator = Navigator.of(sheetContext);
                  await ref
                      .read(shoppingListControllerProvider)
                      .deleteItem(item.id);
                  if (sheetContext.mounted && navigator.canPop()) {
                    navigator.pop();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showManualEditSheet(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
  ) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _ShoppingManualEditSheet(
        item: item,
        t: t,
        onSave: (updated) async {
          await ref
              .read(shoppingListControllerProvider)
              .updateItem(updated);
        },
      ),
    );
  }

  Widget? _buildBadge(BuildContext context, WidgetRef ref, AppLocalizations t, ShoppingListItem item) {
    final personalization = ref.watch(personalizationProvider).asData?.value ?? UserPersonalization.empty();
    final name = item.name.toLowerCase();

    // Check for allergens
    for (final allergy in personalization.allergies) {
      if (name.contains(allergy.toLowerCase())) {
        return _ShoppingBadge(
          label: t.shoppingAllergenWarning(allergy),
          color: Theme.of(context).colorScheme.error,
          icon: CupertinoIcons.exclamationmark_triangle_fill,
        );
      }
    }

    // Check for essentials (based on cuisine)
    for (final cuisine in personalization.cuisinePreferences) {
      if (cuisine == 'Indonesian' && (name.contains('rice') || name.contains('shallot') || name.contains('chili'))) {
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

class _ShoppingManualEditSheet extends StatefulWidget {
  const _ShoppingManualEditSheet({
    required this.item,
    required this.t,
    required this.onSave,
  });

  final ShoppingListItem item;
  final AppLocalizations t;
  final Future<void> Function(ShoppingListItem) onSave;

  @override
  State<_ShoppingManualEditSheet> createState() =>
      _ShoppingManualEditSheetState();
}

class _ShoppingManualEditSheetState extends State<_ShoppingManualEditSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _qtyController;
  late String _category;
  late String _storage;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item.name);
    _qtyController = TextEditingController(text: widget.item.quantity);
    _category = widget.item.category;
    _storage = widget.item.storageType;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _qtyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        MediaQuery.viewInsetsOf(context).bottom +
            AppSpacing.lg +
            MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.t.editRecipe.split(' ').first,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _nameController,
            decoration: InputDecoration(labelText: widget.t.ingredientName),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _qtyController,
            decoration: InputDecoration(labelText: widget.t.quantity),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: InputDecoration(labelText: widget.t.pantryGroupCategory),
            items: [
              'Produce',
              'Protein',
              'Pantry',
              'Dairy',
              'Frozen',
              'Beverages',
              'Other'
            ]
                .map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(switch (c) {
                        'Produce' => widget.t.categoryProduce,
                        'Protein' => widget.t.categoryProtein,
                        'Pantry' => widget.t.categoryPantry,
                        'Dairy' => widget.t.categoryDairy,
                        'Frozen' => widget.t.categoryFrozen,
                        'Beverages' => widget.t.categoryBeverages,
                        _ => widget.t.categoryOther,
                      }),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _category = v!),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: _storage,
            decoration: InputDecoration(labelText: widget.t.pantryGroupStorage),
            items: ['Pantry', 'Fridge', 'Frozen', 'Dry', 'Other']
                .map((s) => DropdownMenuItem(
                      value: s,
                      child: Text(switch (s) {
                        'Pantry' => widget.t.storagePantry,
                        'Fridge' => widget.t.storageFridge,
                        'Frozen' => widget.t.storageFrozen,
                        'Dry' => widget.t.storageDry,
                        _ => widget.t.storageOther,
                      }),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _storage = v!),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: _busy
                ? const AppleLoadingIndicator(size: 20, strokeWidth: 2)
                : Text(widget.t.save),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final updated = widget.item.copyWith(
        name: _nameController.text,
        quantity: _qtyController.text,
        category: _category,
        storageType: _storage,
      );
      await widget.onSave(updated);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _ShoppingAddSheetBody extends ConsumerStatefulWidget {
  const _ShoppingAddSheetBody({
    required this.title,
    required this.itemHint,
    required this.quantityHint,
    required this.buttonLabel,
  });

  final String title;
  final String itemHint;
  final String quantityHint;
  final String buttonLabel;

  @override
  ConsumerState<_ShoppingAddSheetBody> createState() =>
      _ShoppingAddSheetBodyState();
}

class _ShoppingAddSheetBodyState extends ConsumerState<_ShoppingAddSheetBody> {
  final _itemController = TextEditingController();
  final _quantityController = TextEditingController();
  var _isAdding = false;

  @override
  void dispose() {
    _itemController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KitchenQuickAddCard(
      title: widget.title,
      primaryController: _itemController,
      primaryHint: widget.itemHint,
      secondaryController: _quantityController,
      secondaryHint: widget.quantityHint,
      buttonLabel: widget.buttonLabel,
      buttonIcon: CupertinoIcons.cart_badge_plus,
      isAdding: _isAdding,
      onAdd: _addItem,
    );
  }

  Future<void> _addItem() async {
    if (_isAdding) return;
    setState(() => _isAdding = true);
    try {
      await ref
          .read(shoppingListControllerProvider)
          .addItem(
            name: _itemController.text,
            quantity: _quantityController.text,
          );
      if (mounted) Navigator.of(context).pop();
    } finally {
      // Avoid setState if we've already popped and are being disposed
      if (mounted) setState(() => _isAdding = false);
    }
  }
}

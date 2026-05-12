import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_state_panel.dart';
import '../../../../shared/widgets/inputs/kitchen_quick_add_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/list_items/ingredient_status_card.dart';
import '../providers/shopping_list_provider.dart';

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
  var _isAdding = false;

  @override
  void dispose() {
    _itemController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final itemsAsync = ref.watch(shoppingListProvider);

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
        final unchecked = items.where((item) => !item.isChecked).toList();
        final checked = items.where((item) => item.isChecked).toList();

        return ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.md,
            AppSpacing.screenPadding,
            AppSpacing.huge + MediaQuery.of(context).padding.bottom,
          ),
          children: [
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
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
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
            category: _inferCategory(_itemController.text),
          );
      _itemController.clear();
      _quantityController.clear();
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  String _inferCategory(String value) {
    final item = value.toLowerCase();
    if (item.contains('chicken') ||
        item.contains('beef') ||
        item.contains('fish') ||
        item.contains('egg')) {
      return 'Protein';
    }
    if (item.contains('rice') ||
        item.contains('oil') ||
        item.contains('flour') ||
        item.contains('pasta')) {
      return 'Pantry';
    }
    if (item.contains('milk') ||
        item.contains('cheese') ||
        item.contains('yogurt')) {
      return 'Dairy';
    }
    return 'Produce';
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
}

class _ShoppingSummary extends StatelessWidget {
  const _ShoppingSummary({required this.items});

  final List<ShoppingListItem> items;

  @override
  Widget build(BuildContext context) {
    final remaining = items.where((item) => !item.isChecked).length;
    final done = items.length - remaining;
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: AppRadius.cardRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Row(
          children: [
            Icon(
              CupertinoIcons.bag_fill,
              color: theme.colorScheme.onPrimaryContainer,
            ),
            const SizedBox(width: AppSpacing.base),
            Expanded(
              child: Text(
                AppLocalizations.of(context)!.shoppingRemainingCount(remaining),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            Text(
              '$done/${items.length}',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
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

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: IngredientStatusCard(
        title: item.name,
        subtitle: [
          if (item.quantity.isNotEmpty) item.quantity,
          item.category,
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
        trailing: Checkbox.adaptive(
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
                  await ref
                      .read(shoppingListControllerProvider)
                      .deleteItem(item.id);
                  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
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
      if (mounted) setState(() => _isAdding = false);
    }
  }
}

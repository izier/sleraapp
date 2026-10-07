import 'dart:async';

import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/app/shell/widgets/floating_nav_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/culinary_quantity_formatter.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/utils/allergen_dictionary.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/inputs/kitchen_quick_add_card.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/inputs/unified_item_sheet.dart';
import '../../../../shared/widgets/inputs/voice_item_capture_sheet.dart';
import '../../../../shared/widgets/inputs/voice_item_batch_review_sheet.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../domain/entities/confidence_level.dart';
import '../../domain/entities/pantry_item.dart';
import '../../domain/entities/pantry_line.dart';
import '../../domain/entities/pantry_write_exception.dart';
import '../../domain/extensions/pantry_item_ui.dart';
import '../../domain/mappers/pantry_line_ui_mapper.dart';
import '../../../../shared/widgets/list_items/probabilistic_pantry_tile.dart';
import '../providers/pantry_providers.dart';
import '../providers/pantry_selection_provider.dart';
import 'pantry_chef_sheet.dart';
import '../../../chat/presentation/widgets/share_to_chat_sheet.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import 'subwidgets/receipt_forwarder_pairing_sheet.dart';

/// Pantry list UI (smart add, sections, tiles). Use inside a [TabBarView], full
/// [Scaffold], or nested scroll view — set [topSpacerHeight] and [showInlineActions] accordingly.
class PantryListContent extends ConsumerStatefulWidget {
  const PantryListContent({
    super.key,
    this.topSpacerHeight = 0,
    this.showInlineActions = false,
    this.onScanBarcode,
    this.primary,
  });

  /// Extra space above the form (e.g. for a transparent app bar overlay).
  final double topSpacerHeight;

  /// When true, shows scan + add icons above the smart field (for embedded tabs).
  final bool showInlineActions;

  /// Callback triggered when tapping the scan barcode button.
  final VoidCallback? onScanBarcode;

  /// Overrides whether the internal lists attach to the route's primary scroll
  /// controller. Useful when multiple pantry/shopping lists share one screen.
  final bool? primary;

  @override
  ConsumerState<PantryListContent> createState() => _PantryListContentState();

  static const _allUnits = [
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
  ];

  static void showAddSheet(
    BuildContext context,
    WidgetRef ref, {
    String? initialBarcode,
  }) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    final data = await UnifiedItemSheet.show(
      context,
      title: t.pantryAddSheetTitle,
      type: UnifiedItemType.pantry,
      useNavbarPadding: true,
      unitOptions: _allUnits,
      initialBarcode: initialBarcode,
    );

    if (data == null) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) {
      messenger.showSnackBar(SnackBar(content: Text(t.notAuthenticated)));
      return;
    }

    try {
      final householdId = await resolvePantryHouseholdId(user);
      await ref
          .read(pantryRepositoryProvider)
          .appendSmartParseAdd(
            userId: user.id,
            householdId: householdId,
            actorUserId: user.id,
            draft: (
              name: data.name.toLowerCase(),
              amount: data.quantity,
              unit: data.unit,
              confidence: ConfidenceLevel.high,
            ),
            barcode: data.barcode ?? initialBarcode,
          );
      messenger.showSnackBar(SnackBar(content: Text(t.pantryItemAdded)));
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(t.errorSomethingWentWrong)),
      );
    }
  }

  static Future<void> _confirm(
    WidgetRef ref,
    BuildContext context,
    String lineId,
    AppLocalizations t,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) {
      messenger.showSnackBar(SnackBar(content: Text(t.notAuthenticated)));
      return;
    }
    try {
      final householdId = await resolvePantryHouseholdId(user);
      await ref
          .read(pantryRepositoryProvider)
          .confirmLineInStock(
            householdId: householdId,
            actorUserId: user.id,
            lineId: lineId,
          );
    } catch (_) {
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(t.errorSomethingWentWrong)),
        );
      }
    }
  }

  static void _showEditMenu(
    BuildContext context,
    WidgetRef ref,
    PantryItem item, // Explicit type for clarity
    AppLocalizations t,
  ) {
    AppBottomSheet.show<void>(
      context: context,
      title: t.menu,
      useNavbarPadding: true,
      child: Builder(
        builder: (menuContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(CupertinoIcons.paperplane_fill),
              title: Text(t.sendToChatAction, style: AppTypography.labelMedium),
              onTap: () {
                Navigator.pop(menuContext);
                ShareToChatSheet.show(
                  context,
                  content: ShareablePantryItemContent(
                    name: item.name,
                    amount: item.amount,
                    unit: item.unit,
                  ),
                );
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(CupertinoIcons.pencil),
              title: Text(t.edit, style: AppTypography.labelMedium),
              onTap: () {
                Navigator.pop(menuContext);
                _showManualEditSheet(context, ref, item, t);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(CupertinoIcons.trash, color: AppColors.error),
              title: Text(
                t.delete,
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.error,
                ),
              ),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                final user = ref.read(authStateProvider).value;
                Navigator.pop(menuContext); // Dismiss menu immediately
                if (user != null) {
                  try {
                    final householdId = await resolvePantryHouseholdId(user);
                    await ref
                        .read(pantryRepositoryProvider)
                        .deleteLine(householdId: householdId, lineId: item.id);
                  } catch (e) {
                    messenger.showSnackBar(
                      SnackBar(content: Text(e.toString())),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  static void _showManualEditSheet(
    BuildContext context,
    WidgetRef ref,
    PantryItem item,
    AppLocalizations t,
  ) async {
    final lines = ref.read(pantryLinesProvider).value ?? [];
    final line = lines.firstWhere((l) => l.id == item.id);

    final data = await UnifiedItemSheet.show(
      context,
      title: t.editRecipe.split(' ').first,
      type: UnifiedItemType.pantry,
      initialName: line.displayName,
      initialQuantity: line.quantityValue,
      initialUnit: line.quantityUnit,
      initialStatus: line.quantityConfidence >= 0.9
          ? 1.0
          : (line.quantityConfidence >= 0.4 ? 0.5 : 0.0),
      initialCategory: line.category,
      initialStorageType: line.storageType,
      initialShelfLifeDays: line.shelfLifeDays,
      initialLocationLabel: line.locationLabel,
      initialNote: '', // PantryLine doesn't have notes yet in entity
      useNavbarPadding: true,
      unitOptions: _allUnits,
      isEditing: true,
    );

    if (data == null) return;
    if (!context.mounted) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    final userName = user.displayName.isNotEmpty
        ? user.displayName
        : user.username;

    final updated = line.copyWith(
      displayName: data.name.toLowerCase(),
      quantityValue: data.quantity,
      quantityUnit: data.unit,
      quantityConfidence: data.status,
      identityConfidence: data.status != null
          ? (data.status! >= 0.9 ? 0.94 : 0.6)
          : null,
      category: data.category,
      storageType: data.storageType,
      shelfLifeDays: data.shelfLifeDays,
      locationLabel: data.locationLabel,
      lastModifiedByUserId: user.id,
      lastModifiedByName: userName,
      lastUpdatedAt: DateTime.now(),
    );

    final messenger = ScaffoldMessenger.of(context);
    try {
      final householdId = await resolvePantryHouseholdId(user);
      await ref
          .read(pantryRepositoryProvider)
          .updateLine(
            householdId: householdId,
            line: updated,
            expectedLastUpdatedAt: line.lastUpdatedAt,
          );
    } on PantryWriteConflictException {
      messenger.showSnackBar(SnackBar(content: Text(t.pantryUpdateConflict)));
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(t.errorSomethingWentWrong)),
      );
    }
  }
}

String _pantryQuantityLabel(
  PantryLine line,
  UserPersonalization personalization,
  String languageCode,
) {
  return CulinaryQuantityFormatter.displayAmount(
    quantity: line.quantityValue,
    unit: line.quantityUnit,
    isMetric: personalization.isMetric,
    region: personalization.region,
    languageCode: languageCode,
    style: personalization.quantityDisplayStyle,
  );
}

class _PantryListContentState extends ConsumerState<PantryListContent> {
  final _pantryController = TextEditingController();
  final _searchController = TextEditingController();
  var _isParsingInline = false;
  var _isDeletingSelected = false;
  String _searchQuery = '';
  String _groupBy = 'Category'; // 'Category', 'Storage', 'Status'

  @override
  void dispose() {
    _pantryController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSelection(String id) {
    final selected = ref.read(selectedPantryItemIdsProvider);
    final next = Set<String>.from(selected);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    ref.read(selectedPantryItemIdsProvider.notifier).state = next;
  }

  Future<void> _deleteSelected() async {
    final selected = ref.read(selectedPantryItemIdsProvider);
    if (selected.isEmpty || _isDeletingSelected) return;

    final t = AppLocalizations.of(context)!;
    final confirmed = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.delete,
      message: 'Delete ${selected.length} items?',
      confirmText: t.delete,
      isDestructive: true,
    );

    if (confirmed == true) {
      final user = ref.read(authStateProvider).value;
      if (user != null) {
        final repo = ref.read(pantryRepositoryProvider);
        final selectedSnapshot = Set<String>.from(selected);
        setState(() => _isDeletingSelected = true);
        ref.read(selectedPantryItemIdsProvider.notifier).state = {};
        try {
          final householdId = await resolvePantryHouseholdId(user);
          await repo.deleteLines(
            householdId: householdId,
            lineIds: selectedSnapshot,
          );
        } catch (e) {
          if (mounted) {
            ref.read(selectedPantryItemIdsProvider.notifier).state =
                selectedSnapshot;
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(e.toString())));
          }
        } finally {
          if (mounted) setState(() => _isDeletingSelected = false);
        }
      }
    }
  }

  Future<void> _addAllEmptyToShopping(List<PantryLine> emptyLines) async {
    if (emptyLines.isEmpty) return;

    final t = AppLocalizations.of(context)!;
    final controller = ref.read(shoppingListControllerProvider);
    final messenger = ScaffoldMessenger.of(context);

    try {
      for (final line in emptyLines) {
        await controller.addItem(
          name: line.displayName,
          quantity: line.quantityValue > 0
              ? line.quantityValue.toString()
              : '1',
        );
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(t.shoppingRecipeIngredientsAdded(emptyLines.length)),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(t.errorSomethingWentWrong)),
      );
    }
  }

  Future<void> _quickConsume(PantryLine line) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final prevLine = line;

    final newQty = (line.quantityValue > 1.0) ? line.quantityValue - 1.0 : 0.0;
    final newStatus = newQty <= 0 ? 'empty' : (line.status ?? 'in_stock');
    final newConfidence = newQty <= 0 ? 0.0 : line.quantityConfidence;

    final updated = line.copyWith(
      quantityValue: newQty,
      status: newStatus,
      quantityConfidence: newConfidence,
      lastUpdatedAt: DateTime.now(),
      lastModifiedByUserId: user.id,
      lastModifiedByName: user.displayName.isNotEmpty
          ? user.displayName
          : user.username,
    );

    try {
      final householdId = await resolvePantryHouseholdId(user);
      await ref
          .read(pantryRepositoryProvider)
          .updateLine(
            householdId: householdId,
            line: updated,
            expectedLastUpdatedAt: line.lastUpdatedAt,
          );

      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('${line.displayName} consumed'),
          action: SnackBarAction(
            label: t.undo,
            onPressed: () async {
              try {
                await ref
                    .read(pantryRepositoryProvider)
                    .updateLine(
                      householdId: householdId,
                      line: prevLine,
                      expectedLastUpdatedAt: updated.lastUpdatedAt,
                    );
              } catch (_) {}
            },
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(t.errorSomethingWentWrong)),
      );
    }
  }

  Future<void> _quickAddToShopping(PantryLine line) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(shoppingListControllerProvider)
          .addItem(
            name: line.displayName,
            quantity: line.quantityUnit.isNotEmpty
                ? '1 ${line.quantityUnit}'
                : '1',
            category: line.category,
            storageType: line.storageType,
          );
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(t.shoppingItemAdded),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(t.errorSomethingWentWrong)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final linesAsync = ref.watch(pantryLinesProvider);
    final personalizationAsync = ref.watch(personalizationProvider);
    final selectedIds = ref.watch(selectedPantryItemIdsProvider);
    final isSelectionMode = ref.watch(pantrySelectionModeProvider);
    final languageCode = Localizations.localeOf(context).languageCode;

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

    return linesAsync.when(
      data: (lines) {
        final personalization =
            personalizationAsync.asData?.value ?? UserPersonalization.empty();

        final rawLines = lines
            .where(
              (l) =>
                  l.category != 'Leftovers' &&
                  !l.ingredientId.startsWith('leftover_'),
            )
            .toList();

        final filteredLines = _searchQuery.isEmpty
            ? rawLines
            : rawLines
                  .where(
                    (e) => e.displayName.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ),
                  )
                  .toList();

        return ListView(
          primary: widget.primary,
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            SizedBox(height: widget.topSpacerHeight),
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
                                      selectedPantryItemIdsProvider.notifier,
                                    )
                                    .state =
                                {};
                          },
                    child: Text(t.cancel),
                  ),
                  SleraIconButton.tonal(
                    icon: CupertinoIcons.paperplane_fill,
                    tooltip: t.shareListToChat,
                    onPressed: selectedIds.isEmpty
                        ? null
                        : () {
                            final selectedItems = rawLines
                                .where((l) => selectedIds.contains(l.id))
                                .map(
                                  (l) =>
                                      '${l.displayName} (${l.quantityValue} ${l.quantityUnit})',
                                )
                                .toList();
                            ShareToChatSheet.show(
                              context,
                              content: ShareableShoppingListContent(
                                title: t.pantry,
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
                    onPressed: rawLines.isEmpty
                        ? null
                        : () {
                            ShareToChatSheet.show(
                              context,
                              content: ShareableShoppingListContent(
                                title: t.pantry,
                                items: rawLines
                                    .map(
                                      (l) =>
                                          '${l.displayName} (${l.quantityValue} ${l.quantityUnit})',
                                    )
                                    .toList(),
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
                    label: t.pantryGroupStatus,
                    icon: CupertinoIcons.clock,
                    selected: _groupBy == 'Status',
                    onSelected: () => setState(() => _groupBy = 'Status'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (widget.showInlineActions)
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SleraIconButton.tonal(
                      size: SleraIconButtonSize.small,
                      icon: CupertinoIcons.barcode_viewfinder,
                      tooltip: widget.onScanBarcode != null
                          ? t.scanBarcode
                          : t.pantryScanComingSoon,
                      onPressed:
                          widget.onScanBarcode ??
                          () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(t.pantryScanComingSoon)),
                            );
                          },
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    SleraIconButton.tonal(
                      size: SleraIconButtonSize.small,
                      icon: CupertinoIcons.chat_bubble_2_fill,
                      tooltip: t.receiptForwarderTitle,
                      onPressed: () =>
                          ReceiptForwarderPairingSheet.show(context),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    SleraIconButton.tonal(
                      size: SleraIconButtonSize.small,
                      icon: CupertinoIcons.plus,
                      tooltip: t.pantryAddSheetTitle,
                      onPressed: () =>
                          PantryListContent.showAddSheet(context, ref),
                    ),
                  ],
                ),
              ),
            if (widget.showInlineActions) const SizedBox(height: AppSpacing.sm),
            KitchenQuickAddCard(
              title: t.pantryQuickAddTitle,
              primaryController: _pantryController,
              primaryHint: t.pantrySmartAddHint,
              buttonLabel: t.pantryAddItem,
              buttonIcon: CupertinoIcons.archivebox,
              isAdding: _isParsingInline,
              onAdd: () => unawaited(_addInline(_pantryController.text, t)),
              onVoiceInput: () => unawaited(_addFromVoice(t)),
              voiceTooltip: t.voiceItemTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            InkWell(
              onTap: () => PantryChefSheet.show(context),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.primaryContainer,
                      Theme.of(context).colorScheme.tertiaryContainer,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: Icon(
                        CupertinoIcons.sparkles,
                        color: Theme.of(context).colorScheme.onPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chef Slera — Cook from Pantry',
                            style: AppTypography.subheadline.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(
                                context,
                              ).colorScheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Generate custom recipes with AI using your owned ingredients.',
                            style: AppTypography.caption1.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer
                                  .withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      CupertinoIcons.chevron_right_circle_fill,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _PantrySummaryCard(
              total: lines.length,
              ready: lines.where((e) => e.effectiveConfidence >= 0.8).length,
              uncertain: lines
                  .where(
                    (e) =>
                        (e.effectiveConfidence > 0.2 &&
                        e.effectiveConfidence < 0.8),
                  )
                  .length,
              empty: lines.where((e) => e.effectiveConfidence <= 0.2).length,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_groupBy == 'Status') ...[
              _PantrySection(
                title: t.pantryInStock,
                emptyMessage: t.pantryEmptyInStock,
                childCount: filteredLines
                    .where((e) => e.effectiveConfidence >= 0.8)
                    .length,
                itemBuilder: (_, index) {
                  final line = filteredLines
                      .where((e) => e.effectiveConfidence >= 0.8)
                      .toList()[index];
                  final item = line.toPantryItem();
                  final isStaple = personalization.computedStaples.any(
                    (s) =>
                        line.displayName.toLowerCase().contains(
                          s.toLowerCase(),
                        ) ||
                        s.toLowerCase().contains(
                          line.displayName.toLowerCase(),
                        ),
                  );
                  return ProbabilisticPantryTile(
                    id: item.id,
                    name: item.name,
                    amount: _pantryQuantityLabel(
                      line,
                      personalization,
                      languageCode,
                    ),
                    confidence: item.confidence01,
                    attributionLabel: _attributionForLine(line),
                    isSelected: selectedIds.contains(item.id),
                    selectionMode: isSelectionMode,
                    isStaple: isStaple,
                    onSelectionChanged: (v) => _toggleSelection(item.id),
                    onLongPress: () => _toggleSelection(item.id),
                    onTap: () =>
                        PantryListContent._showEditMenu(context, ref, item, t),
                    onQuickConsume: () => _quickConsume(line),
                    onQuickAddToShopping: () => _quickAddToShopping(line),
                    badge: _buildBadge(line, personalization, t),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              _PantrySection(
                title: t.pantryMightBeOut,
                emptyMessage: t.pantryEmptyUncertain,
                initiallyExpanded: true,
                childCount: filteredLines
                    .where(
                      (e) =>
                          (e.effectiveConfidence > 0.2 &&
                          e.effectiveConfidence < 0.8),
                    )
                    .length,
                trailing: Icon(
                  CupertinoIcons.sparkles,
                  size: AppSpacing.md,
                  color: Theme.of(context).colorScheme.primary,
                ),
                itemBuilder: (_, index) {
                  final line = filteredLines
                      .where(
                        (e) =>
                            (e.effectiveConfidence > 0.2 &&
                            e.effectiveConfidence < 0.8),
                      )
                      .toList()[index];
                  final item = line.toPantryItem();
                  final isStaple = personalization.computedStaples.any(
                    (s) =>
                        line.displayName.toLowerCase().contains(
                          s.toLowerCase(),
                        ) ||
                        s.toLowerCase().contains(
                          line.displayName.toLowerCase(),
                        ),
                  );
                  return ProbabilisticPantryTile(
                    id: item.id,
                    name: item.name,
                    amount: _pantryQuantityLabel(
                      line,
                      personalization,
                      languageCode,
                    ),
                    confidence: item.confidence01,
                    attributionLabel: _attributionForLine(line),
                    isSelected: selectedIds.contains(item.id),
                    selectionMode: isSelectionMode,
                    isStaple: isStaple,
                    onSelectionChanged: (v) => _toggleSelection(item.id),
                    onLongPress: () => _toggleSelection(item.id),
                    onTap: () =>
                        PantryListContent._showEditMenu(context, ref, item, t),
                    onConfirm: () =>
                        PantryListContent._confirm(ref, context, item.id, t),
                    onQuickConsume: () => _quickConsume(line),
                    onQuickAddToShopping: () => _quickAddToShopping(line),
                    badge: _buildBadge(line, personalization, t),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              _PantrySection(
                title: t.pantryStatusOut,
                emptyMessage: '',
                initiallyExpanded: true,
                childCount: filteredLines
                    .where((e) => e.effectiveConfidence <= 0.2)
                    .length,
                trailing: TextButton(
                  onPressed: () => _addAllEmptyToShopping(
                    filteredLines
                        .where((e) => e.effectiveConfidence <= 0.2)
                        .toList(),
                  ),
                  child: Text(t.shoppingAddItem),
                ),
                itemBuilder: (_, index) {
                  final line = filteredLines
                      .where((e) => e.effectiveConfidence <= 0.2)
                      .toList()[index];
                  final item = line.toPantryItem();
                  final isStaple = personalization.computedStaples.any(
                    (s) =>
                        line.displayName.toLowerCase().contains(
                          s.toLowerCase(),
                        ) ||
                        s.toLowerCase().contains(
                          line.displayName.toLowerCase(),
                        ),
                  );
                  return ProbabilisticPantryTile(
                    id: item.id,
                    name: item.name,
                    amount: _pantryQuantityLabel(
                      line,
                      personalization,
                      languageCode,
                    ),
                    confidence: item.confidence01,
                    attributionLabel: _attributionForLine(line),
                    isSelected: selectedIds.contains(item.id),
                    selectionMode: isSelectionMode,
                    isStaple: isStaple,
                    onSelectionChanged: (v) => _toggleSelection(item.id),
                    onLongPress: () => _toggleSelection(item.id),
                    onTap: () =>
                        PantryListContent._showEditMenu(context, ref, item, t),
                    onQuickConsume: () => _quickConsume(line),
                    onQuickAddToShopping: () => _quickAddToShopping(line),
                    badge: _buildBadge(line, personalization, t),
                  );
                },
              ),
            ] else ...[
              for (final group in _getGroups(filteredLines))
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: _PantrySection(
                    title: getLabel(group.key),
                    emptyMessage: '',
                    childCount: group.value.length,
                    itemBuilder: (_, index) {
                      final line = group.value[index];
                      final item = line.toPantryItem();
                      final isStaple = personalization.computedStaples.any(
                        (s) =>
                            line.displayName.toLowerCase().contains(
                              s.toLowerCase(),
                            ) ||
                            s.toLowerCase().contains(
                              line.displayName.toLowerCase(),
                            ),
                      );
                      return ProbabilisticPantryTile(
                        id: item.id,
                        name: item.name,
                        amount: _pantryQuantityLabel(
                          line,
                          personalization,
                          languageCode,
                        ),
                        confidence: item.confidence01,
                        attributionLabel: _attributionForLine(line),
                        isSelected: selectedIds.contains(item.id),
                        selectionMode: isSelectionMode,
                        isStaple: isStaple,
                        onSelectionChanged: (v) => _toggleSelection(item.id),
                        onLongPress: () => _toggleSelection(item.id),
                        onTap: () => PantryListContent._showEditMenu(
                          context,
                          ref,
                          item,
                          t,
                        ),
                        onConfirm: item.isProbabilisticUi
                            ? () => PantryListContent._confirm(
                                ref,
                                context,
                                item.id,
                                t,
                              )
                            : null,
                        onQuickConsume: () => _quickConsume(line),
                        onQuickAddToShopping: () => _quickAddToShopping(line),
                        badge: _buildBadge(line, personalization, t),
                      );
                    },
                  ),
                ),
            ],
            if (rawLines.isEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              AppEmptyState(
                icon: CupertinoIcons.archivebox,
                title: t.pantryEmptyTitle,
                message: t.pantryEmptyMessage,
                isFullPage: true,
              ),
            ],
            SizedBox(height: FloatingNavBar.totalHeight(context)),
          ],
        );
      },
      loading: () => ListView(
        primary: widget.primary,
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          SizedBox(height: widget.topSpacerHeight + AppSpacing.xl),
          const Center(child: AppleLoadingIndicator()),
        ],
      ),
      error: (e, _) => ListView(
        primary: widget.primary,
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          SizedBox(height: widget.topSpacerHeight),
          AppEmptyState.error(
            title: t.errorSomethingWentWrong,
            message: e.toString(),
          ),
        ],
      ),
    );
  }

  String? _attributionForLine(PantryLine line) {
    if (line.lastModifiedByName != null &&
        line.lastModifiedByName!.isNotEmpty) {
      return 'Updated by ${line.lastModifiedByName}';
    }
    if (line.addedByName != null && line.addedByName!.isNotEmpty) {
      return 'Added by ${line.addedByName}';
    }
    return null;
  }

  Future<void> _addInline(String text, AppLocalizations t) async {
    final trimmed = text.trim();
    if (_isParsingInline || trimmed.isEmpty) return;
    _pantryController.clear();
    setState(() => _isParsingInline = true);
    try {
      final user = ref.read(authStateProvider).value;
      if (user == null) {
        if (mounted) {
          _pantryController.text = trimmed;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(t.notAuthenticated)));
        }
        return;
      }

      final parsed = UnitConverter.parseSmart(trimmed);
      final householdId = await resolvePantryHouseholdId(user);
      await ref
          .read(pantryRepositoryProvider)
          .appendSmartParseAdd(
            userId: user.id,
            householdId: householdId,
            actorUserId: user.id,
            draft: (
              name: parsed.name.toLowerCase(),
              amount: parsed.quantity,
              unit: parsed.unit,
              confidence: parsed.unit.isNotEmpty
                  ? ConfidenceLevel.high
                  : ConfidenceLevel.medium,
            ),
          );

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.pantryItemAdded)));
      }
    } catch (e) {
      if (mounted) {
        _pantryController.text = trimmed;
        final message = e.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              message.contains('LegacyJavaScriptObject')
                  ? t.errorSomethingWentWrong
                  : message,
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isParsingInline = false);
    }
  }

  Future<void> _addFromVoice(AppLocalizations t) async {
    if (_isParsingInline) return;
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
      title: t.pantryAddSheetTitle,
      items: [
        for (final parsed in itemsToReview)
          UnifiedItemData(
            name: parsed.name,
            quantity: parsed.quantity,
            unit: parsed.unit,
            status: parsed.unit.isNotEmpty ? 1.0 : 0.5,
            price: parsed.price,
            isRemove: parsed.isRemove,
          ),
      ],
      source: 'voice',
    );
    if (!mounted || reviewedItems == null) return;
    await _addReviewedPantryItems(reviewedItems, t);
  }

  Future<void> _addReviewedPantryItems(
    List<UnifiedItemData> items,
    AppLocalizations t,
  ) async {
    if (_isParsingInline) return;
    final validItems = items
        .where((item) => item.name.trim().isNotEmpty)
        .toList(growable: false);
    if (validItems.isEmpty) return;

    setState(() => _isParsingInline = true);
    try {
      final user = ref.read(authStateProvider).value;
      if (user == null) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(t.notAuthenticated)));
        }
        return;
      }

      final householdId = await resolvePantryHouseholdId(user);
      final repository = ref.read(pantryRepositoryProvider);
      final currentLines = ref.read(pantryLinesProvider).value ?? [];
      for (final data in validItems) {
        if (data.isRemove) {
          final nameLower = data.name.toLowerCase().trim();
          final matching = currentLines
              .where(
                (line) => line.displayName.toLowerCase().trim() == nameLower,
              )
              .toList();
          for (final line in matching) {
            await repository.deleteLine(
              householdId: householdId,
              lineId: line.id,
            );
          }
        } else {
          await repository.appendSmartParseAdd(
            userId: user.id,
            householdId: householdId,
            actorUserId: user.id,
            price: data.price,
            currency: data.currency,
            city: data.city,
            district: data.district,
            subdistrict: data.subdistrict,
            storeName: data.storeName,
            storeType: data.storeType,
            draft: (
              name: data.name.toLowerCase(),
              amount: data.quantity,
              unit: data.unit,
              confidence: _confidenceFromReviewStatus(data.status),
            ),
          );
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.pantryItemAdded)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.errorSomethingWentWrong)));
      }
    } finally {
      if (mounted) setState(() => _isParsingInline = false);
    }
  }

  ConfidenceLevel _confidenceFromReviewStatus(double? status) {
    final value = status ?? 1.0;
    if (value >= 0.9) return ConfidenceLevel.high;
    if (value >= 0.4) return ConfidenceLevel.medium;
    if (value > 0) return ConfidenceLevel.low;
    return ConfidenceLevel.empty;
  }

  Widget? _buildBadge(
    PantryLine line,
    UserPersonalization personalization,
    AppLocalizations t,
  ) {
    final name = line.displayName.toLowerCase();

    // 1. Check for allergens
    for (final allergy in personalization.allergies) {
      if (AllergenDictionary.matchesAllergy(allergy, name)) {
        return _PantryBadge(
          label: t.pantryAllergenWarning(allergy),
          color: Theme.of(context).colorScheme.error,
          icon: CupertinoIcons.exclamationmark_triangle_fill,
        );
      }
    }

    // 2. Check for expiration
    // If effective confidence is significantly lower than quantity confidence, it's decaying
    final isExpiring =
        line.quantityValue > 0 &&
        line.quantityConfidence >= 0.7 &&
        line.effectiveConfidence < 0.6 &&
        line.effectiveConfidence > 0.2;

    if (isExpiring) {
      return _PantryBadge(
        label: t.pantryExpiringSoon,
        color: AppColors.warning,
        icon: CupertinoIcons.clock_fill,
      );
    }

    // 3. Check for personalized staples
    final isPersonalizedStaple = personalization.computedStaples.any(
      (staple) =>
          name.contains(staple.toLowerCase()) ||
          staple.toLowerCase().contains(name),
    );

    if (isPersonalizedStaple) {
      return _PantryBadge(
        label: t.pantryPersonalizedStaple,
        color: Theme.of(context).colorScheme.primary,
        icon: CupertinoIcons.star_fill,
      );
    }

    // Fallback: Check for staples (based on cuisine) - existing logic
    for (final cuisine in personalization.cuisinePreferences) {
      // Very simple mapping for demo
      if (cuisine == 'Indonesian' &&
          (name.contains('nasi') ||
              name.contains('rice') ||
              name.contains('bawang'))) {
        return _PantryBadge(
          label: t.pantryPersonalizedStaple,
          color: Theme.of(context).colorScheme.primary,
          icon: CupertinoIcons.star_fill,
        );
      }
    }

    return null;
  }

  List<MapEntry<String, List<PantryLine>>> _getGroups(List<PantryLine> lines) {
    final groups = <String, List<PantryLine>>{};
    for (final line in lines) {
      final key = _groupBy == 'Category' ? line.category : line.storageType;
      groups.putIfAbsent(key, () => []).add(line);
    }
    final sortedEntries = groups.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return sortedEntries;
  }
}

class _PantrySummaryCard extends StatelessWidget {
  const _PantrySummaryCard({
    required this.total,
    required this.ready,
    required this.uncertain,
    required this.empty,
  });

  final int total;
  final int ready;
  final int uncertain;
  final int empty;

  @override
  Widget build(BuildContext context) {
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
            icon: CupertinoIcons.archivebox,
            count: total,
            label: t.pantry,
            color: theme.colorScheme.primary,
          ),
          const _SummaryVerticalDivider(),
          _SummaryStat(
            icon: CupertinoIcons.check_mark_circled,
            count: ready,
            label: t.pantryStatusReady,
            color: AppColors.success,
          ),
          const _SummaryVerticalDivider(),
          _SummaryStat(
            icon: CupertinoIcons.question_circle,
            count: uncertain,
            label: t.pantryStatusUnsure,
            color: AppColors.warning,
          ),
          const _SummaryVerticalDivider(),
          _SummaryStat(
            icon: CupertinoIcons.clear_circled,
            count: empty,
            label: t.pantryStatusOut,
            color: theme.colorScheme.error,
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

class _PantrySection extends StatefulWidget {
  const _PantrySection({
    required this.title,
    required this.emptyMessage,
    required this.childCount,
    required this.itemBuilder,
    this.trailing,
    this.initiallyExpanded = true,
  });

  final String title;
  final String emptyMessage;
  final int childCount;
  final IndexedWidgetBuilder itemBuilder;
  final Widget? trailing;
  final bool initiallyExpanded;

  @override
  State<_PantrySection> createState() => _PantrySectionState();
}

class _PantrySectionState extends State<_PantrySection> {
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
        if (_isExpanded) ...[
          if (widget.childCount == 0 && widget.emptyMessage.isNotEmpty)
            AppEmptyState(
              icon: CupertinoIcons.info,
              title: widget.emptyMessage,
              compact: true,
            )
          else
            for (var i = 0; i < widget.childCount; i++)
              widget.itemBuilder(context, i),
        ],
      ],
    );
  }
}

class _PantryBadge extends StatelessWidget {
  const _PantryBadge({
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

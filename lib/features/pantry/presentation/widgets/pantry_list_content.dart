import 'dart:async';
import 'dart:math' as math;

import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/app/shell/widgets/floating_nav_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/route_names.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/utils/culinary_quantity_formatter.dart';
import '../../../../shared/utils/kitchen_quantity_stepper.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../../../../shared/utils/allergen_dictionary.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/inputs/unified_item_sheet.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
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
import '../../../chat/presentation/widgets/share_to_chat_sheet.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import 'subwidgets/pantry_leftovers_shelf.dart';
import 'subwidgets/pantry_ready_to_cook_shelf.dart';
import '../../../search/domain/entities/search_history_entry.dart';
import '../../../search/presentation/providers/search_history_provider.dart';
import '../../../kitchen/presentation/utils/kitchen_voice_add_helper.dart';
import '../../../../services/audio/sound_service.dart';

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

  static const _allUnits = UnitConverter.allKitchenUnits;

  static Future<void> showAddSheet(
    BuildContext context,
    WidgetRef ref, {
    String? initialBarcode,
  }) async {
    final t = AppLocalizations.of(context)!;
    if (!requireSignedInUser(context, ref)) {
      return;
    }
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final data = await UnifiedItemSheet.show(
      context,
      title: t.pantryAddSheetTitle,
      type: UnifiedItemType.pantry,
      useNavbarPadding: true,
      unitOptions: _allUnits,
      initialBarcode: initialBarcode,
    );

    if (data == null || !context.mounted) return;

    final confidence = data.status == null
        ? ConfidenceLevel.high
        : (data.status! >= 0.8
              ? ConfidenceLevel.high
              : (data.status! > 0.2
                    ? ConfidenceLevel.medium
                    : ConfidenceLevel.empty));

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
              confidence: confidence,
            ),
            status: data.status,
            category: data.category,
            storageType: data.storageType,
            shelfLifeDays: data.shelfLifeDays,
            locationLabel: data.locationLabel,
            price: data.price,
            currency: data.currency,
            city: data.city,
            district: data.district,
            subdistrict: data.subdistrict,
            barcode: data.barcode ?? initialBarcode,
          );
      if (context.mounted) {
        SleraToast.success(context, t.pantryItemAdded);
      }
    } catch (e, st) {
      debugPrint('[PantryListContent] showAddSheet error: $e\n$st');
      if (context.mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    }
  }

  static Future<void> _confirm(
    WidgetRef ref,
    BuildContext context,
    String lineId,
    AppLocalizations t,
  ) async {
    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) {
      SleraToast.error(context, t.notAuthenticated);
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
    } catch (e, st) {
      debugPrint('[PantryListContent] _confirm error: $e\n$st');
      if (context.mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    }
  }

  static void _showEditMenu(
    BuildContext context,
    WidgetRef ref,
    PantryItem item, // Explicit type for clarity
    AppLocalizations t,
  ) {
    AppBottomSheet.showActionMenu(
      context: context,
      title: t.menu,
      useNavbarPadding: true,
      items: [
        SleraActionSheetItem(
          appIcon: AppIcons.send,
          title: t.sendToChatAction,
          onTap: () {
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
        SleraActionSheetItem(
          appIcon: AppIcons.edit,
          title: t.edit,
          onTap: () => _showManualEditSheet(context, ref, item, t),
        ),
        SleraActionSheetItem(
          appIcon: AppIcons.delete,
          title: t.delete,
          destructive: true,
          onTap: () async {
            final user = ref.read(authStateProvider).value;
            if (user != null) {
              try {
                final householdId = await resolvePantryHouseholdId(user);
                await ref
                    .read(pantryRepositoryProvider)
                    .deleteLine(householdId: householdId, lineId: item.id);
              } catch (e) {
                if (context.mounted) {
                  SleraToast.error(context, e.toString());
                }
              }
            }
          },
        ),
      ],
    );
  }

  static Future<void> _showManualEditSheet(
    BuildContext context,
    WidgetRef ref,
    PantryItem item,
    AppLocalizations t,
  ) async {
    final lines = ref.read(pantryLinesProvider).value ?? [];
    PantryLine? line;
    for (final candidate in lines) {
      if (candidate.id == item.id) {
        line = candidate;
        break;
      }
    }
    if (line == null) {
      if (context.mounted) {
        SleraToast.warning(context, t.pantryUpdateConflict);
      }
      return;
    }

    final data = await UnifiedItemSheet.show(
      context,
      title: t.edit,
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
      if (context.mounted) {
        SleraToast.warning(context, t.pantryUpdateConflict);
      }
    } catch (_) {
      if (context.mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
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
  final _searchController = TextEditingController();
  var _isDeletingSelected = false;
  String _searchQuery = '';
  String _groupBy = 'Category'; // 'Category', 'Storage', 'Status'
  final Set<String> _collapsedSections = {};

  @override
  void dispose() {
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
            SleraToast.error(context, e.toString());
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

    try {
      await controller.addItems([
        for (final line in emptyLines)
          (
            name: line.displayName,
            quantity: line.quantityValue > 0
                ? (line.quantityUnit.trim().isNotEmpty
                      ? '${line.quantityValue} ${line.quantityUnit.trim()}'
                      : line.quantityValue.toString())
                : (line.quantityUnit.trim().isNotEmpty
                      ? '1 ${line.quantityUnit.trim()}'
                      : '1'),
            category: line.category.isNotEmpty ? line.category : null,
            storageType: line.storageType.isNotEmpty ? line.storageType : null,
            price: null,
            currency: null,
            ingredientId: line.ingredientId.trim().isNotEmpty
                ? line.ingredientId
                : null,
            needsMapping: line.ingredientId.trim().isNotEmpty ? false : null,
          ),
      ]);
      if (mounted) {
        SleraToast.success(
          context,
          t.shoppingRecipeIngredientsAdded(emptyLines.length),
          actionLabel: t.tapToView,
          openRoute: '${RouteNames.kitchen}?tab=shopping',
        );
      }
    } catch (_) {
      if (mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    }
  }

  Future<void> _quickConsume(PantryLine line) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    final t = AppLocalizations.of(context)!;
    final prevLine = line;

    final newQty = KitchenQuantityStepper.decrement(
      line.quantityValue,
      line.quantityUnit,
    );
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

      ref.read(soundServiceProvider).play(
            newQty <= 0
                ? SleraSound.leftoverCleared
                : SleraSound.actionPop,
            haptic: newQty <= 0 ? SleraHaptic.medium : SleraHaptic.light,
          );

      if (mounted) {
        SleraToast.info(
          context,
          t.pantryConsumedToast(line.displayName),
          duration: const Duration(seconds: 4),
          actionLabel: t.undo,
          onAction: () async {
            try {
              await ref
                  .read(pantryRepositoryProvider)
                  .updateLine(
                    householdId: householdId,
                    line: prevLine,
                    expectedLastUpdatedAt: updated.lastUpdatedAt,
                  );
            } catch (e, st) {
              debugPrint('[PantryListContent] undo quickConsume error: $e\n$st');
            }
          },
        );
      }
    } catch (e, st) {
      debugPrint('[PantryListContent] _quickConsume error: $e\n$st');
      if (mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    }
  }

  Future<void> _discardLeftover(PantryLine line) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    try {
      final householdId = await resolvePantryHouseholdId(user);
      await ref
          .read(pantryRepositoryProvider)
          .deleteLine(householdId: householdId, lineId: line.id);
    } catch (e, st) {
      debugPrint('[PantryListContent] _discardLeftover error: $e\n$st');
      if (mounted) {
        SleraToast.error(
          context,
          AppLocalizations.of(context)!.errorSomethingWentWrong,
        );
      }
    }
  }

  Future<void> _finishAllLeftover(PantryLine line) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    final updated = line.copyWith(
      quantityValue: 0.0,
      status: 'empty',
      quantityConfidence: 0.0,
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
      ref.read(soundServiceProvider).play(
            SleraSound.leftoverCleared,
            haptic: SleraHaptic.medium,
          );
    } catch (e, st) {
      debugPrint('[PantryListContent] _finishAllLeftover error: $e\n$st');
      if (mounted) {
        SleraToast.error(
          context,
          AppLocalizations.of(context)!.errorSomethingWentWrong,
        );
      }
    }
  }

  Future<void> _quickAddToShopping(PantryLine line) async {
    final t = AppLocalizations.of(context)!;
    final hasIngredientId =
        line.ingredientId.trim().isNotEmpty &&
        line.ingredientId.trim() != 'unknown_ingredient';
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
            ingredientId: hasIngredientId ? line.ingredientId : null,
            needsMapping: hasIngredientId ? false : null,
          );
      ref.read(soundServiceProvider).play(
            SleraSound.actionPop,
            haptic: SleraHaptic.selection,
          );
      if (mounted) {
        SleraToast.success(
          context,
          t.shoppingItemAdded,
          actionLabel: t.tapToView,
          openRoute: '${RouteNames.kitchen}?tab=shopping',
        );
      }
    } catch (_) {
      if (mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    ref.listen<AsyncValue<List<PantryLine>>>(pantryLinesProvider, (_, next) {
      final currentLines = next.asData?.value;
      if (currentLines == null) return;
      final selected = ref.read(selectedPantryItemIdsProvider);
      if (selected.isEmpty) return;
      final validIds = currentLines.map((l) => l.id).toSet();
      final pruned = selected.where(validIds.contains).toSet();
      if (pruned.length != selected.length) {
        ref.read(selectedPantryItemIdsProvider.notifier).state = pruned;
      }
    });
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

    final ext = AppThemeExtension.of(context);

    return linesAsync.when(
      data: (lines) {
        final personalization =
            personalizationAsync.asData?.value ?? UserPersonalization.empty();

        final lowerQuery = _searchQuery.toLowerCase();
        final hasQuery = lowerQuery.isNotEmpty;
        final isStatusGroup = _groupBy == 'Status';

        final rawLines = <PantryLine>[];
        final leftoverLines = <PantryLine>[];
        final filteredLines = <PantryLine>[];
        final inStockLines = <PantryLine>[];
        final uncertainLines = <PantryLine>[];
        final outLines = <PantryLine>[];
        var readyCount = 0;
        var uncertainCount = 0;
        var emptyCount = 0;

        for (final line in lines) {
          final confidence = line.effectiveConfidence;
          if (confidence >= 0.8) {
            readyCount++;
          } else if (confidence > 0.2) {
            uncertainCount++;
          } else {
            emptyCount++;
          }

          final isLeftover =
              line.category == 'Leftovers' ||
              line.ingredientId.startsWith('leftover_');
          if (isLeftover) {
            leftoverLines.add(line);
            continue;
          }

          rawLines.add(line);
          if (hasQuery && !line.displayName.toLowerCase().contains(lowerQuery)) {
            continue;
          }
          filteredLines.add(line);
          if (isStatusGroup) {
            if (confidence >= 0.8) {
              inStockLines.add(line);
            } else if (confidence > 0.2) {
              uncertainLines.add(line);
            } else {
              outLines.add(line);
            }
          }
        }

        final lowerComputedStaples = personalization.computedStaples
            .map((s) => s.toLowerCase())
            .toList(growable: false);
        bool isStapleLine(PantryLine line) {
          final lowerName = line.displayName.toLowerCase();
          return lowerComputedStaples.any(
            (s) => lowerName.contains(s) || s.contains(lowerName),
          );
        }

        Widget buildLineTile(
          PantryLine line, {
          bool includeConfirm = false,
        }) {
          final item = line.toPantryItem();
          return RepaintBoundary(
            key: ValueKey(item.id),
            child: ProbabilisticPantryTile(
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
              isStaple: isStapleLine(line),
              onSelectionChanged: (_) => _toggleSelection(item.id),
              onLongPress: () => _toggleSelection(item.id),
              onTap: () =>
                  PantryListContent._showEditMenu(context, ref, item, t),
              onConfirm:
                  includeConfirm ||
                      (item.isProbabilisticUi && _groupBy != 'Status')
                  ? () => PantryListContent._confirm(
                      ref,
                      context,
                      item.id,
                      t,
                    )
                  : null,
              onQuickConsume: () => _quickConsume(line),
              onQuickAddToShopping: () => _quickAddToShopping(line),
              badge: _buildBadge(
                line,
                personalization,
                lowerComputedStaples,
                t,
              ),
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
              AppSpacing.md,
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
                          searchHistoryProvider(SearchScope.pantry).notifier,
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
                                  .read(selectedPantryItemIdsProvider.notifier)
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
                      if (widget.topSpacerHeight > 0)
                        SizedBox(height: widget.topSpacerHeight),
                      if (_searchQuery.isEmpty) ...[
                        if (leftoverLines.isNotEmpty) ...[
                          PantryLeftoversShelf(
                            leftovers: leftoverLines,
                            onEatOneServing: (line) => _quickConsume(line),
                            onFinishAll: (line) => _finishAllLeftover(line),
                            onDiscard: (line) => _discardLeftover(line),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        const PantryReadyToCookShelf(),
                        _PantrySummaryCard(
                          total: lines.length,
                          ready: readyCount,
                          uncertain: uncertainCount,
                          empty: emptyCount,
                        ),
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
                                tooltip: t.pantryAddSheetTitle,
                                onPressed: () =>
                                    PantryListContent.showAddSheet(context, ref),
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
                                        isShopping: false,
                                      );
                                      break;
                                    case 'batch':
                                      runKitchenTextBatchAddFlow(
                                        context,
                                        ref,
                                        isShopping: false,
                                      );
                                      break;
                                    case 'share':
                                      if (rawLines.isNotEmpty) {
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
                                  if (rawLines.isNotEmpty)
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
                                  isShopping: false,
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
                                  isShopping: false,
                                ),
                              ),
                              SizedBox(width: actionGap),
                              SleraIconButton.tonal(
                                size: actionButtonSize,
                                appIcon: AppIcons.send,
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
                              SizedBox(width: actionGap),
                              SleraIconButton.tonal(
                                size: actionButtonSize,
                                appIcon: AppIcons.add,
                                tooltip: t.pantryAddSheetTitle,
                                onPressed: () =>
                                    PantryListContent.showAddSheet(context, ref),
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
                            label: t.pantryGroupCategory,
                            appIcon: AppIcons.grid,
                            selected: _groupBy == 'Category',
                            onSelected: () =>
                                setState(() => _groupBy = 'Category'),
                          ),
                          SleraFilterChip(
                            label: t.pantryGroupStorage,
                            appIcon: AppIcons.kitchen,
                            selected: _groupBy == 'Storage',
                            onSelected: () =>
                                setState(() => _groupBy = 'Storage'),
                          ),
                          SleraFilterChip(
                            label: t.pantryGroupStatus,
                            appIcon: AppIcons.timer,
                            selected: _groupBy == 'Status',
                            onSelected: () =>
                                setState(() => _groupBy = 'Status'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (widget.showInlineActions) ...[
                        Align(
                          alignment: Alignment.centerRight,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SleraIconButton.tonal(
                                size: SleraIconButtonSize.small,
                                appIcon: AppIcons.barcode,
                                tooltip: widget.onScanBarcode != null
                                    ? t.scanBarcode
                                    : t.pantryScanComingSoon,
                                onPressed:
                                    widget.onScanBarcode ??
                                    () {
                                      SleraToast.info(
                                        context,
                                        t.pantryScanComingSoon,
                                      );
                                    },
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              SleraIconButton.tonal(
                                size: SleraIconButtonSize.small,
                                appIcon: AppIcons.docText,
                                tooltip: t.textBatchAddTitle,
                                onPressed: () => runKitchenTextBatchAddFlow(
                                  context,
                                  ref,
                                  isShopping: false,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              SleraIconButton.tonal(
                                size: SleraIconButtonSize.small,
                                appIcon: AppIcons.add,
                                tooltip: t.pantryAddSheetTitle,
                                onPressed: () =>
                                    PantryListContent.showAddSheet(context, ref),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ],
                  ),
                ),
              ),
            ];

            void addSectionSlivers({
              required String sectionKey,
              required String title,
              required String emptyMessage,
              required List<PantryLine> sectionLines,
              Widget? trailing,
              bool includeConfirm = false,
              double bottomSpacing = AppSpacing.lg,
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
                                if (!isExpanded && sectionLines.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: AppSpacing.sm,
                                    ),
                                    child: SleraBadge(
                                      label: '${sectionLines.length}',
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

              if (isExpanded) {
                if (sectionLines.isEmpty && emptyMessage.isNotEmpty) {
                  slivers.add(
                    SliverPadding(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: AppEmptyState(
                          iconPair: AppIcons.info,
                          title: emptyMessage,
                          compact: true,
                        ),
                      ),
                    ),
                  );
                } else if (sectionLines.isNotEmpty) {
                  slivers.add(
                    SliverPadding(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                      ),
                      sliver: SliverList.builder(
                        itemCount: sectionLines.length,
                        itemBuilder: (_, index) => buildLineTile(
                          sectionLines[index],
                          includeConfirm: includeConfirm,
                        ),
                      ),
                    ),
                  );
                }
              }

              if (bottomSpacing > 0) {
                slivers.add(
                  SliverToBoxAdapter(child: SizedBox(height: bottomSpacing)),
                );
              }
            }

            if (_groupBy == 'Status') {
              addSectionSlivers(
                sectionKey: 'status:in_stock',
                title: t.pantryInStock,
                emptyMessage: t.pantryEmptyInStock,
                sectionLines: inStockLines,
              );
              addSectionSlivers(
                sectionKey: 'status:uncertain',
                title: t.pantryMightBeOut,
                emptyMessage: t.pantryEmptyUncertain,
                sectionLines: uncertainLines,
                includeConfirm: true,
                trailing: AppIcon(
                  AppIcons.aiSparkles,
                  size: AppIconSize.inline,
                  color: ext.aiText,
                ),
              );
              addSectionSlivers(
                sectionKey: 'status:out',
                title: t.pantryStatusOut,
                emptyMessage: '',
                sectionLines: outLines,
                bottomSpacing: 0,
                trailing: SleraButton.ghost(
                  size: SleraButtonSize.small,
                  label: t.shoppingAddItem,
                  onPressed: () => _addAllEmptyToShopping(outLines),
                ),
              );
            } else {
              final groups = _getGroups(filteredLines);
              for (var i = 0; i < groups.length; i++) {
                final group = groups[i];
                addSectionSlivers(
                  sectionKey: '$_groupBy:${group.key}',
                  title: getLabel(group.key),
                  emptyMessage: '',
                  sectionLines: group.value,
                  bottomSpacing: i < groups.length - 1 ? AppSpacing.lg : 0,
                );
              }
            }

            if (rawLines.isEmpty) {
              slivers.add(
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSpacing.lg,
                    horizontalPadding,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: AppEmptyState.empty(
                      iconPair: AppIcons.kitchen,
                      title: t.pantryEmptyTitle,
                      message: t.pantryEmptyMessage,
                      isFullPage: true,
                      action: SleraButton.filled(
                        onPressed: () =>
                            PantryListContent.showAddSheet(context, ref),
                        label: t.pantryAddSheetTitle,
                        icon: const AppIcon(
                          AppIcons.add,
                          size: AppIconSize.inline,
                          color: AppColors.textOnPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            } else if (filteredLines.isEmpty && _searchQuery.isNotEmpty) {
              slivers.add(
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSpacing.lg,
                    horizontalPadding,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: AppEmptyState.searchEmpty(
                      query: _searchQuery,
                      title: t.pantrySearchEmpty(_searchQuery),
                      message: t.noSearchResultsHint,
                      onClear: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      isFullPage: true,
                    ),
                  ),
                ),
              );
            }

            slivers.add(
              SliverToBoxAdapter(
                child: SizedBox(
                  height: FloatingNavBar.totalHeight(context) + AppSpacing.md,
                ),
              ),
            );

            return CustomScrollView(primary: widget.primary, slivers: slivers);
          },
        );
      },
      loading: () => ListView(
        primary: widget.primary,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          FloatingNavBar.totalHeight(context) + AppSpacing.md,
        ),
        children: [
          SizedBox(height: widget.topSpacerHeight + AppSpacing.xl),
          const Center(child: AppleLoadingIndicator()),
        ],
      ),
      error: (e, _) => ListView(
        primary: widget.primary,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          FloatingNavBar.totalHeight(context) + AppSpacing.md,
        ),
        children: [
          SizedBox(height: widget.topSpacerHeight),
          AppEmptyState.error(
            title: t.errorSomethingWentWrong,
            message: e.toString(),
            action: SleraButton.outlined(
              label: t.tryAgain,
              onPressed: () => ref.invalidate(pantryLinesProvider),
            ),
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

  Widget? _buildBadge(
    PantryLine line,
    UserPersonalization personalization,
    List<String> lowerComputedStaples,
    AppLocalizations t,
  ) {
    final name = line.displayName.toLowerCase();

    // 1. Check for allergens
    for (final allergy in personalization.allergies) {
      if (AllergenDictionary.matchesAllergy(allergy, name)) {
        return SleraBadge(
          label: t.pantryAllergenWarning(allergy),
          tone: SleraBadgeTone.error,
          icon: AppIcons.warning,
          compact: true,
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
      return SleraBadge(
        label: t.pantryExpiringSoon,
        tone: SleraBadgeTone.warning,
        icon: AppIcons.timer,
        compact: true,
      );
    }

    // 3. Check for personalized staples
    final isPersonalizedStaple = lowerComputedStaples.any(
      (staple) => name.contains(staple) || staple.contains(name),
    );

    if (isPersonalizedStaple) {
      return SleraBadge(
        label: t.pantryPersonalizedStaple,
        tone: SleraBadgeTone.primary,
        icon: AppIcons.star,
        compact: true,
      );
    }

    // Fallback: Check for staples (based on cuisine) - existing logic
    for (final cuisine in personalization.cuisinePreferences) {
      // Very simple mapping for demo
      if (cuisine == 'Indonesian' &&
          (name.contains('nasi') ||
              name.contains('rice') ||
              name.contains('bawang'))) {
        return SleraBadge(
          label: t.pantryPersonalizedStaple,
          tone: SleraBadgeTone.primary,
          icon: AppIcons.star,
          compact: true,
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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return SleraCard.tonal(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          _SummaryStat(
            icon: AppIcons.kitchen,
            count: total,
            label: t.pantry,
            color: ext.primaryText,
          ),
          const _SummaryVerticalDivider(),
          _SummaryStat(
            icon: AppIcons.checkCircle,
            count: ready,
            label: t.pantryStatusReady,
            color: ext.successText,
          ),
          const _SummaryVerticalDivider(),
          _SummaryStat(
            icon: AppIcons.help,
            count: uncertain,
            label: t.pantryStatusUnsure,
            color: ext.warningText,
          ),
          const _SummaryVerticalDivider(),
          _SummaryStat(
            icon: AppIcons.close,
            count: empty,
            label: t.pantryStatusOut,
            color: ext.errorText,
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

  final AppIconPair icon;
  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Expanded(
      child: Column(
        children: [
          AppIcon(icon, size: AppIconSize.control, color: color),
          const SizedBox(height: AppSpacing.xs),
          Text(
            count.toString(),
            style: AppTypography.headline.copyWith(color: ext.textPrimary),
          ),
          Text(
            label,
            style: AppTypography.caption2.copyWith(
              color: ext.textSecondary,
              height: 1.15,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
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
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      color: AppThemeExtension.of(context).dividerColor,
    );
  }
}

import 'dart:async';

import 'package:bumbu/app/theme/app_theme.dart';
import 'package:bumbu/app/shell/widgets/floating_nav_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_state_panel.dart';
import '../../../../shared/widgets/inputs/kitchen_quick_add_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../domain/entities/pantry_item.dart';
import '../../domain/entities/pantry_line.dart';
import '../../domain/extensions/pantry_item_ui.dart';
import '../../domain/mappers/pantry_line_ui_mapper.dart';
import '../../domain/services/pantry_quick_parser.dart';
import '../../../../shared/widgets/list_items/probabilistic_pantry_tile.dart';
import '../providers/pantry_providers.dart';

/// Pantry list UI (smart add, sections, tiles). Use inside a [TabBarView], full
/// [Scaffold], or nested scroll view — set [topSpacerHeight] and [showInlineActions] accordingly.
class PantryListContent extends ConsumerStatefulWidget {
  const PantryListContent({
    super.key,
    this.topSpacerHeight = 0,
    this.showInlineActions = false,
  });

  /// Extra space above the form (e.g. for a transparent app bar overlay).
  final double topSpacerHeight;

  /// When true, shows scan + add icons above the smart field (for embedded tabs).
  final bool showInlineActions;

  @override
  ConsumerState<PantryListContent> createState() => _PantryListContentState();

  static void showAddSheet(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return ConstrainedBox(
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
            child: _PantryAddSheetBody(
              title: t.pantryAddSheetTitle,
              hintText: t.pantrySmartAddHint,
              onSubmit: (text) async {
                await Future<void>.delayed(const Duration(milliseconds: 320));
                final saved = await _persistParsed(ref, text);
                if (!sheetContext.mounted) return;
                if (!saved) {
                  final user = ref.read(authStateProvider).asData?.value;
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        user == null
                            ? t.notAuthenticated
                            : t.errorSomethingWentWrong,
                      ),
                    ),
                  );
                  return;
                }
                Navigator.of(sheetContext).pop();
                messenger.showSnackBar(
                  SnackBar(content: Text(t.pantryItemAdded)),
                );
              },
            ),
          ),
        );
      },
    );
  }

  /// Returns `true` if a Firestore write was attempted (and completed without throwing).
  static Future<bool> _persistParsed(WidgetRef ref, String text) async {
    final draft = PantryQuickParser.parse(text);
    if (draft == null) return false;

    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) return false;

    try {
      await ref
          .read(pantryRepositoryProvider)
          .appendSmartParseAdd(
            userId: user.id,
            actorUserId: user.id,
            draft: draft,
          );
      return true;
    } catch (_) {
      return false;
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
      await ref
          .read(pantryRepositoryProvider)
          .confirmLineInStock(
            userId: user.id,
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
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom:
                MediaQuery.viewInsetsOf(context).bottom +
                AppSpacing.lg +
                MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(CupertinoIcons.pencil),
                title: Text(t.editRecipe.split(' ').first), // "Edit"
                onTap: () {
                  Navigator.pop(context);
                  _showManualEditSheet(context, ref, item, t);
                },
              ),
              ListTile(
                leading: const Icon(
                  CupertinoIcons.trash,
                  color: AppColors.error,
                ),
                title: Text(
                  t.delete,
                  style: const TextStyle(color: AppColors.error),
                ),
                onTap: () async {
                  final user = ref.read(authStateProvider).asData?.value;
                  if (user != null) {
                    await ref
                        .read(pantryRepositoryProvider)
                        .deleteLine(userId: user.id, lineId: item.id);
                  }
                  if (context.mounted) Navigator.pop(context);
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }

  static void _showManualEditSheet(
    BuildContext context,
    WidgetRef ref,
    PantryItem item,
    AppLocalizations t,
  ) {
    final lines = ref.read(pantryLinesProvider).value ?? [];
    final line = lines.firstWhere((l) => l.id == item.id);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _PantryManualEditSheet(
        line: line,
        t: t,
        onSave: (updatedLine) async {
          final user = ref.read(authStateProvider).value;
          if (user == null) return;
          await ref
              .read(pantryRepositoryProvider)
              .updateLine(userId: user.id, line: updatedLine);
        },
      ),
    );
  }
}

class _PantryManualEditSheet extends StatefulWidget {
  const _PantryManualEditSheet({
    required this.line,
    required this.t,
    required this.onSave,
  });

  final PantryLine line;
  final AppLocalizations t;
  final Future<void> Function(PantryLine) onSave;

  @override
  State<_PantryManualEditSheet> createState() => _PantryManualEditSheetState();
}

class _PantryManualEditSheetState extends State<_PantryManualEditSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _qtyController;
  late final TextEditingController _unitController;
  late String _category;
  late String _storage;
  late double _confidence;
  late final TextEditingController _shelfLifeController;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.line.displayName);
    _qtyController =
        TextEditingController(text: widget.line.quantityValue.toString());
    _unitController = TextEditingController(text: widget.line.quantityUnit);
    _category = widget.line.category;
    _storage = widget.line.storageType;
    _confidence = widget.line.quantityConfidence;
    _shelfLifeController =
        TextEditingController(text: widget.line.shelfLifeDays.toString());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _qtyController.dispose();
    _unitController.dispose();
    _shelfLifeController.dispose();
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
            widget.t.editRecipe.split(' ').first, // "Edit"
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _nameController,
            decoration: InputDecoration(labelText: widget.t.ingredientName),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _qtyController,
                  decoration: InputDecoration(labelText: widget.t.quantity),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _unitController,
                  decoration: InputDecoration(labelText: widget.t.unit),
                ),
              ),
            ],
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
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<double>(
            initialValue:
                _confidence >= 0.9 ? 1.0 : (_confidence >= 0.5 ? 0.5 : 0.0),
            decoration: const InputDecoration(labelText: 'Status'),
            items: [
              DropdownMenuItem(
                  value: 1.0, child: Text(widget.t.pantryStatusReady)),
              DropdownMenuItem(
                  value: 0.5, child: Text(widget.t.pantryStatusUnsure)),
              DropdownMenuItem(
                  value: 0.0, child: Text(widget.t.pantryStatusOut)),
            ],
            onChanged: (v) => setState(() => _confidence = v!),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _shelfLifeController,
            decoration: InputDecoration(
              labelText: widget.t.pantryShelfLifeDays,
              hintText: widget.t.pantryShelfLifeHint,
            ),
            keyboardType: TextInputType.number,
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
      final updated = widget.line.copyWith(
        displayName: _nameController.text,
        quantityValue: double.tryParse(_qtyController.text) ?? 0,
        quantityUnit: _unitController.text,
        category: _category,
        storageType: _storage,
        quantityConfidence: _confidence,
        identityConfidence: _confidence,
        shelfLifeDays: int.tryParse(_shelfLifeController.text) ?? 30,
        lastUpdatedAt: DateTime.now(),
      );
      await widget.onSave(updated);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _PantryListContentState extends ConsumerState<PantryListContent> {
  final _pantryController = TextEditingController();
  final _searchController = TextEditingController();
  var _isParsingInline = false;
  String _searchQuery = '';
  String _groupBy = 'Category'; // 'Category', 'Storage', 'Status'

  @override
  void dispose() {
    _pantryController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final linesAsync = ref.watch(pantryLinesProvider);
    final personalizationAsync = ref.watch(personalizationProvider);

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
        final personalization = personalizationAsync.asData?.value ?? UserPersonalization.empty();

        final filteredLines = _searchQuery.isEmpty
            ? lines
            : lines
                .where((e) => e.displayName
                    .toLowerCase()
                    .contains(_searchQuery.toLowerCase()))
                .toList();

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            SizedBox(height: widget.topSpacerHeight),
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
                    PopupMenuItem(
                        value: 'Status', child: Text(t.pantryGroupStatus)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (widget.showInlineActions)
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(CupertinoIcons.barcode_viewfinder),
                      tooltip: t.pantryScanComingSoon,
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(t.pantryScanComingSoon)),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(CupertinoIcons.add_circled),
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
              buttonIcon: Icons.inventory_2_outlined,
              isAdding: _isParsingInline,
              onAdd: () => unawaited(_addInline(_pantryController.text, t)),
            ),
            const SizedBox(height: AppSpacing.md),
            _PantrySummaryCard(
              total: lines.length,
              ready: lines.where((e) => e.effectiveConfidence >= 0.9).length,
              uncertain: lines.where((e) => e.effectiveConfidence < 0.9).length,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_groupBy == 'Status') ...[
              _PantrySection(
                title: t.pantryInStock,
                emptyMessage: t.pantryEmptyInStock,
                childCount:
                    filteredLines.where((e) => e.effectiveConfidence >= 0.9).length,
                itemBuilder: (_, index) {
                  final line = filteredLines
                      .where((e) => e.effectiveConfidence >= 0.9)
                      .toList()[index];
                  final item = line.toPantryItem();
                  return ProbabilisticPantryTile(
                    name: item.name,
                    amount: item.displayAmountLabel,
                    confidence: item.confidence01,
                    onTap: () =>
                        PantryListContent._showEditMenu(context, ref, item, t),
                    badge: _buildBadge(line, personalization, t),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              _PantrySection(
                title: t.pantryMightBeOut,
                emptyMessage: t.pantryEmptyUncertain,
                childCount:
                    filteredLines.where((e) => e.effectiveConfidence < 0.9).length,
                trailing: Icon(
                  CupertinoIcons.sparkles,
                  size: AppSpacing.md,
                  color: Theme.of(context).colorScheme.primary,
                ),
                itemBuilder: (_, index) {
                  final line = filteredLines
                      .where((e) => e.effectiveConfidence < 0.9)
                      .toList()[index];
                  final item = line.toPantryItem();
                  return ProbabilisticPantryTile(
                    name: item.name,
                    amount: item.displayAmountLabel,
                    confidence: item.confidence01,
                    onTap: () =>
                        PantryListContent._showEditMenu(context, ref, item, t),
                    onConfirm: () =>
                        PantryListContent._confirm(ref, context, item.id, t),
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
                      return ProbabilisticPantryTile(
                        name: item.name,
                        amount: item.displayAmountLabel,
                        confidence: item.confidence01,
                        onTap: () =>
                            PantryListContent._showEditMenu(context, ref, item, t),
                        onConfirm: item.isProbabilisticUi
                            ? () => PantryListContent._confirm(
                                ref, context, item.id, t)
                            : null,
                        badge: _buildBadge(line, personalization, t),
                      );
                    },
                  ),
                ),
            ],
            if (lines.isEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              AppStatePanel(
                icon: Icons.inventory_2_outlined,
                title: t.pantry,
                message: t.pantrySmartAddHint,
                compact: false,
              ),
            ],
            SizedBox(height: FloatingNavBar.totalHeight(context)),
          ],
        );
      },
      loading: () => ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          SizedBox(height: widget.topSpacerHeight + AppSpacing.xl),
          const Center(child: AppleLoadingIndicator()),
        ],
      ),
      error: (e, _) => ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          SizedBox(height: widget.topSpacerHeight),
          AppStatePanel.error(
            title: t.errorSomethingWentWrong,
            message: e.toString(),
            compact: false,
          ),
        ],
      ),
    );
  }

  Future<void> _addInline(String text, AppLocalizations t) async {
    if (_isParsingInline) return;
    setState(() => _isParsingInline = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 320));
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final saved = await PantryListContent._persistParsed(ref, text);
      if (!mounted) return;
      if (!saved) {
        final user = ref.read(authStateProvider).asData?.value;
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              user == null ? t.notAuthenticated : t.errorSomethingWentWrong,
            ),
          ),
        );
        return;
      }
      messenger.showSnackBar(SnackBar(content: Text(t.pantryItemAdded)));
      _pantryController.clear();
    } finally {
      if (mounted) setState(() => _isParsingInline = false);
    }
  }

  Widget? _buildBadge(PantryLine line, UserPersonalization personalization, AppLocalizations t) {
    final name = line.displayName.toLowerCase();
    
    // Check for allergens
    for (final allergy in personalization.allergies) {
      if (name.contains(allergy.toLowerCase())) {
        return _PantryBadge(
          label: t.pantryAllergenWarning(allergy),
          color: Theme.of(context).colorScheme.error,
          icon: CupertinoIcons.exclamationmark_triangle_fill,
        );
      }
    }

    // Check for staples (based on cuisine)
    for (final cuisine in personalization.cuisinePreferences) {
      // Very simple mapping for demo
      if (cuisine == 'Indonesian' && (name.contains('nasi') || name.contains('rice') || name.contains('bawang'))) {
        return _PantryBadge(
          label: t.pantryPersonalizedStaple,
          color: Theme.of(context).colorScheme.primary,
          icon: CupertinoIcons.star_fill,
        );
      }
      if (cuisine == 'Japanese' && (name.contains('miso') || name.contains('soy') || name.contains('rice'))) {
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
  });

  final int total;
  final int ready;
  final int uncertain;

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

class _PantrySection extends StatelessWidget {
  const _PantrySection({
    required this.title,
    required this.emptyMessage,
    required this.childCount,
    required this.itemBuilder,
    this.trailing,
  });

  final String title;
  final String emptyMessage;
  final int childCount;
  final IndexedWidgetBuilder itemBuilder;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
            trailing ?? const SizedBox.shrink(),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (childCount == 0)
          DecoratedBox(
            decoration: BoxDecoration(
              color: appTheme.cardColor,
              borderRadius: AppRadius.cardRadius,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Text(
                emptyMessage,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          for (var i = 0; i < childCount; i++) itemBuilder(context, i),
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

class _PantryAddSheetBody extends StatefulWidget {
  const _PantryAddSheetBody({
    required this.title,
    required this.hintText,
    required this.onSubmit,
  });

  final String title;
  final String hintText;
  final Future<void> Function(String text) onSubmit;

  @override
  State<_PantryAddSheetBody> createState() => _PantryAddSheetBodyState();
}

class _PantryAddSheetBodyState extends State<_PantryAddSheetBody> {
  final _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KitchenQuickAddCard(
      title: widget.title,
      primaryController: _controller,
      primaryHint: widget.hintText,
      buttonLabel: AppLocalizations.of(context)!.pantryAddItem,
      buttonIcon: CupertinoIcons.archivebox,
      isAdding: _busy,
      onAdd: () => unawaited(_runSubmit(_controller.text)),
    );
  }

  Future<void> _runSubmit(String text) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onSubmit(text);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

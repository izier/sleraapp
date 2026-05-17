import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/utils/unit_converter.dart';
import '../../../features/recipe/presentation/widgets/unit_label.dart';

enum UnifiedItemType { pantry, shopping, recipe }

class UnifiedItemData {
  const UnifiedItemData({
    required this.name,
    required this.quantity,
    required this.unit,
    this.note,
    this.status,
    this.category,
    this.storageType,
    this.shelfLifeDays,
    this.locationLabel,
  });

  final String name;
  final double quantity;
  final String unit;
  final String? note;
  final double? status; // 0.0, 0.5, 1.0
  final String? category;
  final String? storageType;
  final int? shelfLifeDays;
  final String? locationLabel;
}

class UnifiedItemSheet extends ConsumerStatefulWidget {
  const UnifiedItemSheet({
    super.key,
    required this.title,
    required this.type,
    this.initialName,
    this.initialQuantity,
    this.initialUnit,
    this.initialNote,
    this.initialStatus,
    this.initialCategory,
    this.initialStorageType,
    this.initialShelfLifeDays,
    this.initialLocationLabel,
    this.unitOptions = const [],
    this.isEditing = false,
  });

  final String title;
  final UnifiedItemType type;
  final String? initialName;
  final double? initialQuantity;
  final String? initialUnit;
  final String? initialNote;
  final double? initialStatus;
  final String? initialCategory;
  final String? initialStorageType;
  final int? initialShelfLifeDays;
  final String? initialLocationLabel;
  final List<String> unitOptions;
  final bool isEditing;

  static Future<UnifiedItemData?> show(
    BuildContext context, {
    required String title,
    required UnifiedItemType type,
    String? initialName,
    double? initialQuantity,
    String? initialUnit,
    String? initialNote,
    double? initialStatus,
    String? initialCategory,
    String? initialStorageType,
    int? initialShelfLifeDays,
    String? initialLocationLabel,
    List<String> unitOptions = const [],
    bool isEditing = false,
  }) {
    return showModalBottomSheet<UnifiedItemData>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => UnifiedItemSheet(
        title: title,
        type: type,
        initialName: initialName,
        initialQuantity: initialQuantity,
        initialUnit: initialUnit,
        initialNote: initialNote,
        initialStatus: initialStatus,
        initialCategory: initialCategory,
        initialStorageType: initialStorageType,
        initialShelfLifeDays: initialShelfLifeDays,
        initialLocationLabel: initialLocationLabel,
        unitOptions: unitOptions,
        isEditing: isEditing,
      ),
    );
  }

  @override
  ConsumerState<UnifiedItemSheet> createState() => _UnifiedItemSheetState();
}

class _UnifiedItemSheetState extends ConsumerState<UnifiedItemSheet> {
  final _formKey = GlobalKey<FormState>();
  final _smartController = TextEditingController();
  final _nameController = TextEditingController();
  final _qtyController = TextEditingController();
  final _noteController = TextEditingController();
  final _shelfLifeController = TextEditingController();
  final _locationController = TextEditingController();
  
  late String _unit;
  late double _status;
  late String _category;
  late String _storageType;
  var _showSmart = true;

  @override
  void initState() {
    super.initState();
    _unit = widget.initialUnit ?? 'g';
    _status = widget.initialStatus ?? 1.0;
    _category = widget.initialCategory ?? 'Other';
    _storageType = widget.initialStorageType ?? 'Pantry';
    _shelfLifeController.text = (widget.initialShelfLifeDays ?? 30).toString();
    _locationController.text = widget.initialLocationLabel ?? '';

    if (widget.isEditing) {
      _showSmart = false;
      _nameController.text = widget.initialName ?? '';
      _qtyController.text = widget.initialQuantity?.toString() ?? '';
      _noteController.text = widget.initialNote ?? '';
    }
  }

  @override
  void dispose() {
    _smartController.dispose();
    _nameController.dispose();
    _qtyController.dispose();
    _noteController.dispose();
    _shelfLifeController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _onSmartChanged(String val) {
    if (val.isEmpty) return;
    final parsed = UnitConverter.parseSmart(val);
    if (parsed.name.isNotEmpty) {
      _nameController.text = parsed.name;
      _qtyController.text = parsed.quantity == parsed.quantity.toInt()
          ? parsed.quantity.toInt().toString()
          : parsed.quantity.toString();
      if (widget.unitOptions.contains(parsed.unit)) {
        setState(() => _unit = parsed.unit);
      }
    }
  }

  void _submit() {
    if (_showSmart && _smartController.text.isNotEmpty) {
      _onSmartChanged(_smartController.text);
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final name = _nameController.text.trim();
    final qtyText = _qtyController.text.trim().replaceAll(',', '.');
    final qty = double.tryParse(qtyText) ?? 0;
    final note = _noteController.text.trim();

    Navigator.of(context).pop(
      UnifiedItemData(
        name: name.toLowerCase(),
        quantity: qty,
        unit: _unit,
        note: note.isNotEmpty ? note : null,
        status: widget.type == UnifiedItemType.pantry ? _status : null,
        category: widget.type != UnifiedItemType.recipe ? _category : null,
        storageType: widget.type != UnifiedItemType.recipe ? _storageType : null,
        shelfLifeDays: widget.type == UnifiedItemType.pantry ? int.tryParse(_shelfLifeController.text) : null,
        locationLabel: _locationController.text.isNotEmpty ? _locationController.text : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final viewInsets = MediaQuery.of(context).viewInsets;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) => SingleChildScrollView(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.base,
          AppSpacing.screenPadding,
          AppSpacing.screenPadding + viewInsets.bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(widget.title, style: theme.textTheme.titleLarge),
                  if (!widget.isEditing)
                    CupertinoSlidingSegmentedControl<bool>(
                      groupValue: _showSmart,
                      children: {
                        true: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(t.smart, style: theme.textTheme.labelSmall?.copyWith(
                            color: !_showSmart ? theme.colorScheme.onSurfaceVariant : null,
                            fontWeight: _showSmart ? FontWeight.bold : null,
                          )),
                        ),
                        false: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(t.detailed, style: theme.textTheme.labelSmall?.copyWith(
                            color: _showSmart ? theme.colorScheme.onSurfaceVariant : null,
                            fontWeight: !_showSmart ? FontWeight.bold : null,
                          )),
                        ),
                      },
                      onValueChanged: (v) {
                        if (v != null) setState(() => _showSmart = v);
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.base),
              if (_showSmart) ...[
                TextFormField(
                  controller: _smartController,
                  autofocus: true,
                  onChanged: _onSmartChanged,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: t.smart,
                    hintText: t.smartHint,
                    prefixIcon: const Icon(CupertinoIcons.sparkles, size: 20),
                    filled: true,
                    fillColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.1),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (!_showSmart) ...[
                _buildBasicFields(t, theme),
                if (widget.type == UnifiedItemType.pantry) ...[
                  const SizedBox(height: AppSpacing.md),
                  _buildStatusDropdown(t, theme),
                  const SizedBox(height: AppSpacing.md),
                  _buildShelfLifeField(t, theme),
                ],
                if (widget.type != UnifiedItemType.recipe) ...[
                  const SizedBox(height: AppSpacing.md),
                  _buildCategoryDropdown(t, theme),
                  const SizedBox(height: AppSpacing.md),
                  _buildStorageDropdown(t, theme),
                  const SizedBox(height: AppSpacing.md),
                  _buildLocationField(t, theme),
                ],
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _noteController,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: t.ingredientNote,
                    hintText: t.ingredientNoteHint,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(t.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submit,
                      child: Text(t.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBasicFields(AppLocalizations t, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.ingredientName, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        TextFormField(
          controller: _nameController,
          autofocus: true,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            hintText: t.ingredientNameHint,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          validator: (value) => value == null || value.trim().isEmpty
              ? t.errorEmptyIngredientName
              : null,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.quantity, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  TextFormField(
                    controller: _qtyController,
                    textInputAction: TextInputAction.next,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]'))],
                    decoration: const InputDecoration(
                      hintText: '0',
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    validator: (value) {
                      final parsed = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
                      return parsed == null || parsed <= 0 ? t.errorInvalidQuantity : null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.unit, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  SearchAnchor(
                    builder: (context, controller) {
                      return InkWell(
                        onTap: () => controller.openView(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: theme.colorScheme.outlineVariant),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(unitLabel(t, _unit)),
                              const Icon(CupertinoIcons.chevron_down, size: 14),
                            ],
                          ),
                        ),
                      );
                    },
                    suggestionsBuilder: (context, controller) {
                      final query = controller.text.toLowerCase();
                      final filtered = widget.unitOptions.where((u) {
                        final label = unitLabel(t, u).toLowerCase();
                        return u.toLowerCase().contains(query) || label.contains(query);
                      }).toList();

                      return filtered.map((u) => ListTile(
                        title: Text(unitLabel(t, u)),
                        subtitle: Text(u, style: theme.textTheme.labelSmall),
                        onTap: () {
                          setState(() => _unit = u);
                          controller.closeView(u);
                        },
                      ));
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusDropdown(AppLocalizations t, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.pantryGroupStatus, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        DropdownButtonFormField<double>(
          initialValue: _status,
          items: [
            DropdownMenuItem(value: 1.0, child: Text(t.pantryStatusReady)),
            DropdownMenuItem(value: 0.5, child: Text(t.pantryStatusUnsure)),
            DropdownMenuItem(value: 0.0, child: Text(t.pantryStatusOut)),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _status = v);
          },
          decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12)),
        ),
      ],
    );
  }

  Widget _buildShelfLifeField(AppLocalizations t, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.pantryShelfLifeDays, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        TextFormField(
          controller: _shelfLifeController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            hintText: t.pantryShelfLifeHint,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryDropdown(AppLocalizations t, ThemeData theme) {
    final categories = ['Produce', 'Protein', 'Pantry', 'Dairy', 'Frozen', 'Beverages', 'Other'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.pantryGroupCategory, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          initialValue: _category,
          items: categories.map((c) => DropdownMenuItem(value: c, child: Text(_getCategoryLabel(c, t)))).toList(),
          onChanged: (v) {
            if (v != null) setState(() => _category = v);
          },
          decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12)),
        ),
      ],
    );
  }

  Widget _buildStorageDropdown(AppLocalizations t, ThemeData theme) {
    final storageTypes = ['Pantry', 'Fridge', 'Frozen', 'Dry', 'Other'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.pantryGroupStorage, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          initialValue: _storageType,
          items: storageTypes.map((s) => DropdownMenuItem(value: s, child: Text(_getStorageLabel(s, t)))).toList(),
          onChanged: (v) {
            if (v != null) setState(() => _storageType = v);
          },
          decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12)),
        ),
      ],
    );
  }

  Widget _buildLocationField(AppLocalizations t, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.storageOther, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        TextFormField(
          controller: _locationController,
          decoration: const InputDecoration(
            hintText: 'e.g. Shelf A, Top Drawer',
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      ],
    );
  }

  String _getCategoryLabel(String key, AppLocalizations t) {
    return switch (key) {
      'Produce' => t.categoryProduce,
      'Protein' => t.categoryProtein,
      'Pantry' => t.categoryPantry,
      'Dairy' => t.categoryDairy,
      'Frozen' => t.categoryFrozen,
      'Beverages' => t.categoryBeverages,
      _ => t.categoryOther,
    };
  }

  String _getStorageLabel(String key, AppLocalizations t) {
    return switch (key) {
      'Pantry' => t.storagePantry,
      'Fridge' => t.storageFridge,
      'Frozen' => t.storageFrozen,
      'Dry' => t.storageDry,
      _ => t.storageOther,
    };
  }
}

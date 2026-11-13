import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/ai/ai_providers.dart';
import '../../../shared/utils/unit_converter.dart';
import '../media/barcode_scanner_view.dart';
import 'app_dropdown.dart';
import '../../../features/personalization/presentation/providers/personalization_provider.dart';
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
    this.price,
    this.currency,
    this.city,
    this.district,
    this.subdistrict,
    this.isRemove = false,
    this.sourceId,
    this.storeName,
    this.storeType,
    this.barcode,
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
  final double? price;
  final String? currency;
  final String? city;
  final String? district;
  final String? subdistrict;
  final bool isRemove;
  final String? sourceId;
  final String? storeName;
  final String? storeType;
  final String? barcode;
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
    this.initialPrice,
    this.initialCurrency,
    this.initialCity,
    this.initialDistrict,
    this.initialSubdistrict,
    this.initialBarcode,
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
  final double? initialPrice;
  final String? initialCurrency;
  final String? initialCity;
  final String? initialDistrict;
  final String? initialSubdistrict;
  final String? initialBarcode;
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
    double? initialPrice,
    String? initialCurrency,
    String? initialCity,
    String? initialDistrict,
    String? initialSubdistrict,
    String? initialBarcode,
    List<String> unitOptions = const [],
    bool isEditing = false,
    bool useNavbarPadding = false,
  }) {
    return AppBottomSheet.show<UnifiedItemData>(
      context: context,
      title: title,
      useNavbarPadding: useNavbarPadding,
      child: UnifiedItemSheet(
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
        initialPrice: initialPrice,
        initialCurrency: initialCurrency,
        initialCity: initialCity,
        initialDistrict: initialDistrict,
        initialSubdistrict: initialSubdistrict,
        initialBarcode: initialBarcode,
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
  final _priceController = TextEditingController();
  final _cityController = TextEditingController();
  final _districtController = TextEditingController();
  final _subdistrictController = TextEditingController();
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
    _unit =
        widget.initialUnit ??
        (widget.unitOptions.isNotEmpty ? widget.unitOptions.first : '');
    _status = widget.initialStatus ?? 1.0;
    _category = widget.initialCategory ?? 'Other';
    _storageType = widget.initialStorageType ?? 'Pantry';
    _shelfLifeController.text = (widget.initialShelfLifeDays ?? 30).toString();
    _locationController.text = widget.initialLocationLabel ?? '';

    if (widget.isEditing) {
      _showSmart = false;
      _nameController.text = widget.initialName ?? '';
      _qtyController.text = widget.initialQuantity?.toString() ?? '';
      _priceController.text = widget.initialPrice?.toString() ?? '';
      _cityController.text = widget.initialCity ?? '';
      _districtController.text = widget.initialDistrict ?? '';
      _subdistrictController.text = widget.initialSubdistrict ?? '';
      _noteController.text = widget.initialNote ?? '';
    }
  }

  @override
  void dispose() {
    _smartController.dispose();
    _nameController.dispose();
    _qtyController.dispose();
    _priceController.dispose();
    _cityController.dispose();
    _districtController.dispose();
    _subdistrictController.dispose();
    _noteController.dispose();
    _shelfLifeController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _onSmartChanged(String val) {
    if (val.isEmpty) return;
    final parsed = UnitConverter.parseSmart(val);
    if (parsed.name.isNotEmpty) {
      setState(() => _applyParsedSmartInput(parsed));
    }
  }

  void _applyParsedSmartInput(
    ({String name, double quantity, String unit, bool isRemove, double? price})
    parsed,
  ) {
    _nameController.text = parsed.name.trim();
    _qtyController.text = _formatQuantity(parsed.quantity);
    _unit = parsed.unit.trim();
    if (parsed.price != null && parsed.price! > 0) {
      _priceController.text = parsed.price == parsed.price!.toInt()
          ? parsed.price!.toInt().toString()
          : parsed.price!.toString();
    }
  }

  String _formatQuantity(double quantity) {
    return quantity == quantity.toInt()
        ? quantity.toInt().toString()
        : quantity.toString();
  }

  void _submit() {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_showSmart) {
      final parsed = UnitConverter.parseSmart(_smartController.text);
      if (parsed.name.isNotEmpty) {
        _applyParsedSmartInput(parsed);
      }
    }

    final name = _nameController.text.trim();
    final qtyText = _qtyController.text.trim().replaceAll(',', '.');
    final qty = double.tryParse(qtyText) ?? 0;
    final priceText = _priceController.text.trim().replaceAll(',', '.');
    final price = double.tryParse(priceText);
    final city = _cityController.text.trim();
    final district = _districtController.text.trim();
    final subdistrict = _subdistrictController.text.trim();
    final note = _noteController.text.trim();

    Navigator.of(context).pop(
      UnifiedItemData(
        name: name.toLowerCase(),
        quantity: qty,
        unit: _unit,
        note: note.isNotEmpty ? note : null,
        status: widget.type == UnifiedItemType.pantry ? _status : null,
        category: widget.type != UnifiedItemType.recipe ? _category : null,
        storageType: widget.type != UnifiedItemType.recipe
            ? _storageType
            : null,
        shelfLifeDays: widget.type == UnifiedItemType.pantry
            ? int.tryParse(_shelfLifeController.text)
            : null,
        locationLabel: _locationController.text.isNotEmpty
            ? _locationController.text
            : null,
        price: price,
        currency: widget.initialCurrency ??
            ref.read(personalizationProvider).value?.currency ??
            'IDR',
        city: city.isNotEmpty ? city : null,
        district: district.isNotEmpty ? district : null,
        subdistrict: subdistrict.isNotEmpty ? subdistrict : null,
        isRemove: _showSmart
            ? UnitConverter.parseSmart(_smartController.text).isRemove
            : false,
        barcode: widget.initialBarcode,
      ),
    );
  }

  void _scanBarcodeForField() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => BarcodeScannerView(
          onBarcodeDetected: (barcode) async {
            Navigator.of(context).pop();
            final off = ref.read(openFoodFactsServiceProvider);
            final product = await off.lookupBarcode(barcode);
            if (product != null && mounted) {
              setState(() {
                _nameController.text = product.displayName;
                if (product.category != null && product.category!.isNotEmpty) {
                  _category = product.category!;
                }
              });
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.isEditing) ...[
            CupertinoSlidingSegmentedControl<bool>(
              groupValue: _showSmart,
              children: {
                true: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    t.smart,
                    style: AppTypography.footnote.copyWith(
                      color: !_showSmart
                          ? theme.colorScheme.onSurfaceVariant
                          : null,
                      fontWeight: _showSmart ? FontWeight.bold : null,
                    ),
                  ),
                ),
                false: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    t.detailed,
                    style: AppTypography.footnote.copyWith(
                      color: _showSmart
                          ? theme.colorScheme.onSurfaceVariant
                          : null,
                      fontWeight: !_showSmart ? FontWeight.bold : null,
                    ),
                  ),
                ),
              },
              onValueChanged: (v) {
                if (v != null) setState(() => _showSmart = v);
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_showSmart) ...[
            TextFormField(
              controller: _smartController,
              autofocus: true,
              onChanged: _onSmartChanged,
              onFieldSubmitted: (_) => _submit(),
              style: AppTypography.subheadline,
              decoration: InputDecoration(
                labelText: t.smart,
                labelStyle: AppTypography.subheadlineEmphasized,
                hintText: t.smartHint,
                hintStyle: AppTypography.subheadline.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                prefixIcon: const Icon(CupertinoIcons.sparkles, size: 20),
                filled: true,
                fillColor: theme.colorScheme.primaryContainer.withValues(
                  alpha: 0.1,
                ),
              ),
              validator: (value) {
                final parsed = UnitConverter.parseSmart(value ?? '');
                if (parsed.name.trim().isEmpty) {
                  return t.errorEmptyIngredientName;
                }
                return parsed.quantity <= 0 ? t.errorInvalidQuantity : null;
              },
            ),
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
              const SizedBox(height: AppSpacing.md),
              _buildPriceField(t, theme),
            ],
            if (widget.type == UnifiedItemType.shopping) ...[
              const SizedBox(height: AppSpacing.md),
              _buildGranularLocationFields(t, theme),
            ],
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _noteController,
              textInputAction: TextInputAction.done,
              style: AppTypography.subheadline,
              decoration: InputDecoration(
                labelText: t.ingredientNote,
                labelStyle: AppTypography.subheadlineEmphasized,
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
                  child: Text(t.cancel, style: AppTypography.buttonMedium),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: ElevatedButton(
                  onPressed: _submit,
                  child: Text(t.save, style: AppTypography.buttonMedium),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBasicFields(AppLocalizations t, ThemeData theme) {
    final inputFillColor =
        theme.inputDecorationTheme.fillColor ??
        theme.colorScheme.surfaceContainerHighest;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.ingredientName,
          style: AppTypography.footnote.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: _nameController,
          autofocus: !widget.isEditing,
          textInputAction: TextInputAction.next,
          style: AppTypography.subheadline,
          decoration: InputDecoration(
            hintText: t.ingredientNameHint,
            hintStyle: AppTypography.subheadline.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            suffixIcon: IconButton(
              icon: const Icon(CupertinoIcons.barcode_viewfinder),
              tooltip: t.scanBarcode,
              onPressed: _scanBarcodeForField,
            ),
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
                  Text(
                    t.quantity,
                    style: AppTypography.footnote.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextFormField(
                    controller: _qtyController,
                    textInputAction: TextInputAction.next,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
                    ],
                    style: AppTypography.subheadline,
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: AppTypography.subheadline.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(
                        (value ?? '').trim().replaceAll(',', '.'),
                      );
                      return parsed == null || parsed <= 0
                          ? t.errorInvalidQuantity
                          : null;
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
                  Text(
                    t.unit,
                    style: AppTypography.footnote.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SearchAnchor(
                    viewBackgroundColor:
                        theme.inputDecorationTheme.fillColor ??
                        theme.colorScheme.surface,
                    dividerColor: theme.colorScheme.outlineVariant,
                    viewShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    builder: (context, controller) {
                      return InkWell(
                        onTap: () => controller.openView(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.base,
                            vertical: AppSpacing.base,
                          ),
                          decoration: BoxDecoration(
                            color: inputFillColor,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                unitLabel(t, _unit),
                                style: AppTypography.subheadline,
                              ),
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
                        return u.toLowerCase().contains(query) ||
                            label.contains(query);
                      }).toList();

                      return filtered.map(
                        (u) => ListTile(
                          title: Text(
                            unitLabel(t, u),
                            style: AppTypography.subheadlineEmphasized,
                          ),
                          subtitle: Text(
                            u,
                            style: AppTypography.footnote.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          onTap: () {
                            setState(() => _unit = u);
                            controller.closeView(u);
                          },
                        ),
                      );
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
    return AppDropdown<double>(
      value: _status,
      labelText: t.pantryGroupStatus,
      items: [
        DropdownMenuItem(value: 1.0, child: Text(t.pantryStatusReady)),
        DropdownMenuItem(value: 0.5, child: Text(t.pantryStatusUnsure)),
        DropdownMenuItem(value: 0.0, child: Text(t.pantryStatusOut)),
      ],
      onChanged: (v) {
        if (v != null) setState(() => _status = v);
      },
    );
  }

  Widget _buildShelfLifeField(AppLocalizations t, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.pantryShelfLifeDays,
          style: AppTypography.footnote.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: _shelfLifeController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: AppTypography.subheadline,
          decoration: InputDecoration(
            hintText: t.pantryShelfLifeHint,
            hintStyle: AppTypography.subheadline.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryDropdown(AppLocalizations t, ThemeData theme) {
    final categories = [
      'Produce',
      'Protein',
      'Pantry',
      'Dairy',
      'Frozen',
      'Beverages',
      'Other',
    ];
    return AppDropdown<String>(
      value: _category,
      labelText: t.pantryGroupCategory,
      items: categories
          .map(
            (c) => DropdownMenuItem(
              value: c,
              child: Text(_getCategoryLabel(c, t)),
            ),
          )
          .toList(),
      onChanged: (v) {
        if (v != null) setState(() => _category = v);
      },
    );
  }

  Widget _buildStorageDropdown(AppLocalizations t, ThemeData theme) {
    final storageTypes = ['Pantry', 'Fridge', 'Frozen', 'Dry', 'Other'];
    return AppDropdown<String>(
      value: _storageType,
      labelText: t.pantryGroupStorage,
      items: storageTypes
          .map(
            (s) =>
                DropdownMenuItem(value: s, child: Text(_getStorageLabel(s, t))),
          )
          .toList(),
      onChanged: (v) {
        if (v != null) setState(() => _storageType = v);
      },
    );
  }

  Widget _buildLocationField(AppLocalizations t, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.location,
          style: AppTypography.footnote.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: _locationController,
          style: AppTypography.subheadline,
          decoration: InputDecoration(
            hintText: t.shelfLocationHint,
            hintStyle: AppTypography.subheadline.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPriceField(AppLocalizations t, ThemeData theme) {
    final currency = widget.initialCurrency ??
        ref.watch(personalizationProvider).value?.currency ??
        'IDR';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.price,
          style: AppTypography.footnote.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: _priceController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
          ],
          style: AppTypography.subheadline,
          decoration: InputDecoration(
            prefixText: '$currency ',
            prefixStyle: AppTypography.subheadlineEmphasized.copyWith(
              color: theme.colorScheme.primary,
            ),
            hintText: '0',
            hintStyle: AppTypography.subheadline.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGranularLocationFields(AppLocalizations t, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.detailedLocation,
          style: AppTypography.footnote.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _cityController,
                style: AppTypography.caption1,
                decoration: InputDecoration(hintText: t.city, isDense: true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                controller: _districtController,
                style: AppTypography.caption1,
                decoration: InputDecoration(
                  hintText: t.district,
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _subdistrictController,
          style: AppTypography.caption1,
          decoration: InputDecoration(hintText: t.subdistrict, isDense: true),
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

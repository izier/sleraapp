import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/utils/unit_converter.dart';
import '../../../features/recipe/presentation/widgets/unit_label.dart';

class UnifiedItemData {
  const UnifiedItemData({
    required this.name,
    required this.quantity,
    required this.unit,
    this.note,
  });

  final String name;
  final double quantity;
  final String unit;
  final String? note;
}

class UnifiedItemSheet extends ConsumerStatefulWidget {
  const UnifiedItemSheet({
    super.key,
    required this.title,
    this.initialName,
    this.initialQuantity,
    this.initialUnit,
    this.initialNote,
    this.unitOptions = const [],
    this.isEditing = false,
  });

  final String title;
  final String? initialName;
  final double? initialQuantity;
  final String? initialUnit;
  final String? initialNote;
  final List<String> unitOptions;
  final bool isEditing;

  static Future<UnifiedItemData?> show(
    BuildContext context, {
    required String title,
    String? initialName,
    double? initialQuantity,
    String? initialUnit,
    String? initialNote,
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
        initialName: initialName,
        initialQuantity: initialQuantity,
        initialUnit: initialUnit,
        initialNote: initialNote,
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
  late String _unit;
  var _showSmart = true;

  @override
  void initState() {
    super.initState();
    _unit = widget.initialUnit ?? 'g';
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final viewInsets = MediaQuery.of(context).viewInsets;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.base,
        AppSpacing.screenPadding,
        AppSpacing.screenPadding + viewInsets.bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.title, style: theme.textTheme.titleLarge),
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
                        PopupMenuButton<String>(
                          initialValue: _unit,
                          onSelected: (v) => setState(() => _unit = v),
                          itemBuilder: (context) => widget.unitOptions
                              .map((u) => PopupMenuItem(value: u, child: Text(unitLabel(t, u))))
                              .toList(),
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
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
    );
  }
}

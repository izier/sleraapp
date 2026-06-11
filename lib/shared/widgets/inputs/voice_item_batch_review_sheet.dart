import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../modals/app_bottom_sheet.dart';
import 'unified_item_sheet.dart';

class _ReviewItemController {
  _ReviewItemController({
    required UnifiedItemData item,
  })  : nameController = TextEditingController(text: item.name),
        qtyController = TextEditingController(
          text: item.quantity == item.quantity.toInt()
              ? item.quantity.toInt().toString()
              : item.quantity.toString(),
        ),
        unitController = TextEditingController(text: item.unit),
        isRemove = item.isRemove,
        originalItem = item;

  final TextEditingController nameController;
  final TextEditingController qtyController;
  final TextEditingController unitController;
  final bool isRemove;
  final UnifiedItemData originalItem;

  void dispose() {
    nameController.dispose();
    qtyController.dispose();
    unitController.dispose();
  }

  UnifiedItemData toUnifiedItemData() {
    return UnifiedItemData(
      name: nameController.text.trim(),
      quantity: double.tryParse(qtyController.text.trim().replaceAll(',', '.')) ?? 0.0,
      unit: unitController.text.trim(),
      isRemove: isRemove,
      category: originalItem.category,
      storageType: originalItem.storageType,
      status: originalItem.status,
      price: originalItem.price,
      currency: originalItem.currency,
      city: originalItem.city,
      district: originalItem.district,
      subdistrict: originalItem.subdistrict,
    );
  }
}

class VoiceItemBatchReviewSheet extends StatefulWidget {
  const VoiceItemBatchReviewSheet({super.key, required this.initialItems});

  final List<UnifiedItemData> initialItems;

  static Future<List<UnifiedItemData>?> show({
    required BuildContext context,
    required String title,
    required List<UnifiedItemData> items,
  }) {
    if (items.isEmpty) return Future.value(null);
    return AppBottomSheet.show<List<UnifiedItemData>>(
      context: context,
      title: title,
      useNavbarPadding: true,
      child: VoiceItemBatchReviewSheet(initialItems: items),
    );
  }

  @override
  State<VoiceItemBatchReviewSheet> createState() =>
      _VoiceItemBatchReviewSheetState();
}

class _VoiceItemBatchReviewSheetState extends State<VoiceItemBatchReviewSheet> {
  late final List<_ReviewItemController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = widget.initialItems
        .map((item) => _ReviewItemController(item: item))
        .toList();
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < _controllers.length; i++) ...[
          _buildItemCard(context, _controllers[i], i),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (_controllers.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Text(
              t.noSearchResults,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(t.cancel),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton(
                onPressed: _controllers.isEmpty
                    ? null
                    : () => Navigator.of(context).pop(
                          _controllers.map((c) => c.toUnifiedItemData()).toList(),
                        ),
                child: Text(t.confirm),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildItemCard(BuildContext context, _ReviewItemController controller, int index) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                controller.isRemove
                    ? CupertinoIcons.minus_circle_fill
                    : CupertinoIcons.plus_circle_fill,
                color: controller.isRemove
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
                size: 18,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextFormField(
                  controller: controller.nameController,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: t.ingredientNameHint,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: Icon(
                  CupertinoIcons.xmark_circle,
                  color: theme.colorScheme.onSurfaceVariant,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _controllers.removeAt(index).dispose();
                  });
                },
              ),
            ],
          ),
          const Divider(height: 12),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Text(
                      '${t.quantity}: ',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: controller.qtyController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: const InputDecoration(
                          hintText: '1',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Row(
                  children: [
                    Text(
                      '${t.unit}: ',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: controller.unitController,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          hintText: t.unit,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

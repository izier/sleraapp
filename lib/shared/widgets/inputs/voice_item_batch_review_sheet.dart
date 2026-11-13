import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../l10n/app_localizations.dart';
import '../modals/app_bottom_sheet.dart';
import 'unified_item_sheet.dart';

class _ReviewItemController {
  _ReviewItemController({required UnifiedItemData item})
    : nameController = TextEditingController(text: item.name),
      qtyController = TextEditingController(
        text: item.quantity == item.quantity.toInt()
            ? item.quantity.toInt().toString()
            : item.quantity.toString(),
      ),
      unitController = TextEditingController(text: item.unit),
      priceController = TextEditingController(
        text: item.price != null && item.price! > 0
            ? (item.price == item.price!.toInt()
                ? item.price!.toInt().toString()
                : item.price!.toString())
            : '',
      ),
      isRemove = item.isRemove,
      originalItem = item;

  final TextEditingController nameController;
  final TextEditingController qtyController;
  final TextEditingController unitController;
  final TextEditingController priceController;
  final bool isRemove;
  final UnifiedItemData originalItem;

  void dispose() {
    nameController.dispose();
    qtyController.dispose();
    unitController.dispose();
    priceController.dispose();
  }

  UnifiedItemData toUnifiedItemData({
    String? overrideStoreName,
    String? overrideStoreType,
  }) {
    final parsedPrice = double.tryParse(
      priceController.text.trim().replaceAll(',', '.'),
    );
    return UnifiedItemData(
      name: nameController.text.trim(),
      quantity:
          double.tryParse(qtyController.text.trim().replaceAll(',', '.')) ??
          0.0,
      unit: unitController.text.trim(),
      note: originalItem.note,
      isRemove: isRemove,
      category: originalItem.category,
      storageType: originalItem.storageType,
      shelfLifeDays: originalItem.shelfLifeDays,
      locationLabel: originalItem.locationLabel,
      status: originalItem.status,
      price: parsedPrice ?? originalItem.price,
      currency: originalItem.currency ?? 'IDR',
      city: originalItem.city,
      district: originalItem.district,
      subdistrict: originalItem.subdistrict,
      sourceId: originalItem.sourceId,
      storeName: overrideStoreName ?? originalItem.storeName,
      storeType: overrideStoreType ?? originalItem.storeType,
    );
  }
}

class VoiceItemBatchReviewSheet extends StatefulWidget {
  const VoiceItemBatchReviewSheet({
    super.key,
    required this.initialItems,
    this.storeName,
    this.source = 'voice',
  });

  final List<UnifiedItemData> initialItems;
  final String? storeName;
  final String source; // 'voice' or 'receipt'

  static Future<List<UnifiedItemData>?> show({
    required BuildContext context,
    required String title,
    required List<UnifiedItemData> items,
    String? storeName,
    String source = 'voice',
  }) {
    if (items.isEmpty) return Future.value(null);
    return AppBottomSheet.show<List<UnifiedItemData>>(
      context: context,
      title: title,
      useNavbarPadding: true,
      child: VoiceItemBatchReviewSheet(
        initialItems: items,
        storeName: storeName,
        source: source,
      ),
    );
  }

  @override
  State<VoiceItemBatchReviewSheet> createState() =>
      _VoiceItemBatchReviewSheetState();
}

class _VoiceItemBatchReviewSheetState extends State<VoiceItemBatchReviewSheet> {
  static const _iconSize = 18.0;
  static const _removeIconSize = 20.0;
  static const _actionIconSize = 38.0;

  late final List<_ReviewItemController> _controllers;
  late final TextEditingController? _storeNameController;

  @override
  void initState() {
    super.initState();
    _controllers = widget.initialItems
        .map((item) => _ReviewItemController(item: item))
        .toList();
    _storeNameController =
        widget.source == 'receipt' || (widget.storeName?.isNotEmpty ?? false)
            ? TextEditingController(text: widget.storeName ?? '')
            : null;
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    _storeNameController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_storeNameController != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: appTheme.surfaceAltColor,
              borderRadius: AppRadius.cardRadius,
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.building_2_fill,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        t.priceContributionStoreLabel,
                        style: AppTypography.caption2.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      TextFormField(
                        key: const Key('batch-review-store-name'),
                        controller: _storeNameController,
                        style: AppTypography.bodyEmphasized.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                        decoration: InputDecoration(
                          hintText: t.priceContributionStoreHint,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Text(
            t.batchReviewItemCount(_controllers.length),
            style: AppTypography.footnote.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        for (int i = 0; i < _controllers.length; i++) ...[
          _ReviewItemCard(
            key: ValueKey(_controllers[i]),
            controller: _controllers[i],
            source: widget.source,
            index: i,
            onRemove: () {
              setState(() {
                _controllers.removeAt(i).dispose();
              });
            },
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (_controllers.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Text(
              t.noSearchResults,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                  side: BorderSide(color: theme.colorScheme.outlineVariant),
                  foregroundColor: theme.colorScheme.onSurface,
                  textStyle: AppTypography.buttonMedium,
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(t.cancel),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton(
                key: const Key('batch-review-confirm'),
                style: FilledButton.styleFrom(
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  disabledBackgroundColor: appTheme.surfaceAltColor,
                  disabledForegroundColor: theme.colorScheme.onSurfaceVariant,
                  textStyle: AppTypography.buttonMedium,
                ),
                onPressed: _controllers.isEmpty
                    ? null
                    : () {
                        final finalStore = _storeNameController?.text.trim();
                        final storeToSave =
                            finalStore != null && finalStore.isNotEmpty
                                ? finalStore
                                : null;
                        Navigator.of(context).pop(
                          _controllers
                              .map(
                                (c) => c.toUnifiedItemData(
                                  overrideStoreName: storeToSave,
                                ),
                              )
                              .toList(),
                        );
                      },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(CupertinoIcons.checkmark_alt, size: _iconSize),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(child: Text(t.confirm)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ReviewItemCard extends StatelessWidget {
  const _ReviewItemCard({
    super.key,
    required this.controller,
    required this.source,
    required this.index,
    required this.onRemove,
  });

  static const _iconSize = _VoiceItemBatchReviewSheetState._iconSize;
  static const _removeIconSize =
      _VoiceItemBatchReviewSheetState._removeIconSize;
  static const _actionIconSize =
      _VoiceItemBatchReviewSheetState._actionIconSize;

  final _ReviewItemController controller;
  final String source;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final actionColor = controller.isRemove
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    final actionSurface = controller.isRemove
        ? AppColors.errorSurface
        : theme.colorScheme.primaryContainer.withValues(alpha: 0.55);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.72),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.04),
            blurRadius: AppSpacing.md,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: _actionIconSize,
                  height: _actionIconSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: actionSurface,
                    borderRadius: AppRadius.buttonRadius,
                  ),
                  child: Icon(
                    controller.isRemove
                        ? CupertinoIcons.minus_circle_fill
                        : CupertinoIcons.plus_circle_fill,
                    color: actionColor,
                    size: _iconSize,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextFormField(
                    key: Key('batch-review-name-$index'),
                    controller: controller.nameController,
                    maxLines: 2,
                    minLines: 1,
                    textCapitalization: TextCapitalization.sentences,
                    style: AppTypography.bodyEmphasized.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                    decoration: _fieldDecoration(
                      context,
                      hintText: t.ingredientNameHint,
                      borderless: true,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  key: Key('batch-review-remove-$index'),
                  tooltip: t.delete,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.xl,
                    minHeight: AppSpacing.xl,
                  ),
                  icon: Icon(
                    CupertinoIcons.xmark_circle,
                    color: theme.colorScheme.onSurfaceVariant,
                    size: _removeIconSize,
                  ),
                  onPressed: onRemove,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                _ReviewChip(
                  label: controller.isRemove
                      ? t.batchReviewRemoveAction
                      : t.batchReviewAddAction,
                  icon: controller.isRemove
                      ? CupertinoIcons.minus
                      : CupertinoIcons.plus,
                  color: actionColor,
                  backgroundColor: actionSurface,
                ),
                _ReviewChip(
                  label: _confidenceLabel(t),
                  icon: _needsReview
                      ? CupertinoIcons.exclamationmark_circle_fill
                      : CupertinoIcons.checkmark_seal_fill,
                  color: _needsReview ? AppColors.warning : AppColors.success,
                  backgroundColor: _needsReview
                      ? AppColors.warningSurface
                      : AppColors.successSurface,
                ),
                _ReviewChip(
                  label: source == 'receipt'
                      ? t.scanReceipt
                      : t.batchReviewSourceVoice,
                  icon: source == 'receipt'
                      ? CupertinoIcons.doc_text_viewfinder
                      : CupertinoIcons.mic_fill,
                  color: theme.colorScheme.onSurfaceVariant,
                  backgroundColor: appTheme.surfaceAltColor,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _LabeledReviewField(
                    label: t.quantity,
                    child: TextFormField(
                      key: Key('batch-review-quantity-$index'),
                      controller: controller.qtyController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: AppTypography.bodyEmphasized.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                      decoration: _fieldDecoration(context, hintText: '1'),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _LabeledReviewField(
                    label: t.unit,
                    child: TextFormField(
                      key: Key('batch-review-unit-$index'),
                      controller: controller.unitController,
                      style: AppTypography.bodyEmphasized.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                      decoration: _fieldDecoration(
                        context,
                        hintText: t.unit,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _LabeledReviewField(
              label: t.price,
              child: TextFormField(
                key: Key('batch-review-price-$index'),
                controller: controller.priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: AppTypography.bodyEmphasized.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
                decoration: _fieldDecoration(
                  context,
                  hintText: '0',
                  prefixText: '${controller.originalItem.currency ?? 'Rp'} ',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _needsReview {
    final status = controller.originalItem.status;
    return status != null && status < 1.0;
  }

  String _confidenceLabel(AppLocalizations t) =>
      _needsReview ? t.batchReviewNeedsReview : t.batchReviewReady;

  InputDecoration _fieldDecoration(
    BuildContext context, {
    required String hintText,
    String? prefixText,
    bool borderless = false,
  }) {
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    if (borderless) {
      return InputDecoration(
        hintText: hintText,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        hintStyle: AppTypography.body.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
      );
    }

    return InputDecoration(
      hintText: hintText,
      prefixText: prefixText,
      prefixStyle: AppTypography.bodyEmphasized.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      isDense: true,
      filled: true,
      fillColor: appTheme.surfaceAltColor.withValues(alpha: 0.58),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      hintStyle: AppTypography.body.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      border: OutlineInputBorder(
        borderRadius: AppRadius.inputRadius,
        borderSide: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.72),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.inputRadius,
        borderSide: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.72),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.inputRadius,
        borderSide: BorderSide(color: theme.colorScheme.primary),
      ),
    );
  }
}

class _LabeledReviewField extends StatelessWidget {
  const _LabeledReviewField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.footnoteEmphasized.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        child,
      ],
    );
  }
}

class _ReviewChip extends StatelessWidget {
  const _ReviewChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.backgroundColor,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppSpacing.xl),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.chipRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: _VoiceItemBatchReviewSheetState._iconSize,
            color: color,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.buttonSmall.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

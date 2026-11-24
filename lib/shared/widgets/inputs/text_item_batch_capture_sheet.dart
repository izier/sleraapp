import 'package:flutter/services.dart' show Clipboard;
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../l10n/app_localizations.dart';
import '../../utils/unit_converter.dart';
import '../badges/slera_badge.dart';
import '../buttons/slera_button.dart';
import '../feedback/slera_toast.dart';
import '../inputs/app_text_field.dart';
import '../layout/slera_card.dart';
import '../modals/app_bottom_sheet.dart';

/// Bottom sheet allowing users to type or paste multiple ingredients/items as
/// plain text (comma- or line-separated) before reviewing parsed items.
class TextItemBatchCaptureSheet extends StatefulWidget {
  const TextItemBatchCaptureSheet({super.key, this.initialText});

  final String? initialText;

  static Future<String?> show({
    required BuildContext context,
    required bool isShopping,
    String? initialText,
  }) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show<String>(
      context: context,
      title: t.textBatchAddTitle,
      useNavbarPadding: true,
      child: TextItemBatchCaptureSheet(initialText: initialText),
    );
  }

  @override
  State<TextItemBatchCaptureSheet> createState() =>
      _TextItemBatchCaptureSheetState();
}

class _TextItemBatchCaptureSheetState extends State<TextItemBatchCaptureSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final t = AppLocalizations.of(context)!;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!mounted) return;
    if (text.isEmpty) {
      SleraToast.info(context, t.clipboardEmpty);
      return;
    }
    final existing = _controller.text.trim();
    final combined = existing.isEmpty ? text : '$existing\n$text';
    setState(() {
      _controller
        ..text = combined
        ..selection = TextSelection.collapsed(offset: combined.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final rawText = _controller.text;
    final parsedItems = UnitConverter.parseSmartBatch(
      rawText,
    ).where((item) => item.name.trim().isNotEmpty).toList(growable: false);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.textBatchAddSubtitle,
          style: AppTypography.subheadline.copyWith(color: ext.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _controller,
          labelText: t.textBatchInputLabel,
          hintText: t.textBatchInputHint,
          minLines: 4,
          maxLines: 6,
          autofocus: true,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            SleraButton.tonal(
              size: SleraButtonSize.small,
              label: t.textBatchPasteClipboard,
              icon: const AppIcon(AppIcons.copy, size: AppIconSize.inline),
              onPressed: _pasteFromClipboard,
            ),
            const Spacer(),
            if (parsedItems.isNotEmpty)
              SleraBadge(
                label: t.textBatchParsedCount(parsedItems.length),
                icon: AppIcons.check,
                tone: SleraBadgeTone.success,
              ),
          ],
        ),
        if (parsedItems.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          SleraCard.filled(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final item in parsedItems.take(12))
                  SleraBadge(
                    label: _formatParsedPreview(item),
                    tone: item.isRemove
                        ? SleraBadgeTone.warning
                        : SleraBadgeTone.primary,
                    icon: item.isRemove ? AppIcons.remove : AppIcons.check,
                    showBorder: true,
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        SleraButton.filled(
          key: const Key('text-batch-review-submit'),
          label: t.voiceItemReview,
          icon: const AppIcon(
            AppIcons.checkCircle,
            size: AppIconSize.control,
          ),
          width: double.infinity,
          onPressed: parsedItems.isNotEmpty
              ? () => Navigator.of(context).pop(rawText.trim())
              : null,
        ),
      ],
    );
  }

  String _formatParsedPreview(
    ({
      double quantity,
      String unit,
      String name,
      bool isRemove,
      double? price,
    })
    item,
  ) {
    final qty = item.quantity;
    final hasQty = qty > 0;
    final qtyLabel = hasQty
        ? (qty == qty.toInt() ? qty.toInt().toString() : qty.toString())
        : '';
    final unit = item.unit.trim();
    final prefix = [
      if (qtyLabel.isNotEmpty) qtyLabel,
      if (unit.isNotEmpty) unit,
    ].join(' ');
    return prefix.isEmpty ? item.name.trim() : '$prefix ${item.name.trim()}';
  }
}

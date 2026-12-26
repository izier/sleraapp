import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';

enum KitchenActionType {
  scanReceipt,
  scanBarcode,
  voiceAdd,
  textBatchAdd,
  manualAdd,
}

class KitchenActionHubSheet extends StatelessWidget {
  const KitchenActionHubSheet({
    super.key,
    required this.onActionSelected,
  });

  final ValueChanged<KitchenActionType> onActionSelected;

  static Future<void> show({
    required BuildContext context,
    required ValueChanged<KitchenActionType> onActionSelected,
  }) {
    if (!requireSignedInContext(context)) return Future.value();
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show(
      context: context,
      title: t.kitchenActionHubTitle,
      child: KitchenActionHubSheet(onActionSelected: onActionSelected),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget buildIconTile(AppIconPair icon, [Color? color]) => Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color != null
            ? color.withValues(alpha: isDark ? 0.18 : 0.12)
            : ext.surfaceAltColor,
        borderRadius: AppRadius.mdRadius,
      ),
      child: Center(
        child: AppIcon(
          icon,
          size: AppIconSize.control,
          color: color ?? ext.textPrimary,
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.kitchenActionHubSubtitle,
          style: AppTypography.subheadline.copyWith(
            color: ext.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SleraGroupedSection(
          dividerIndent: 68,
          children: [
            SleraListTile(
              leading: buildIconTile(AppIcons.receipt),
              title: t.scanReceipt,
              subtitle: Localizations.localeOf(context).languageCode.startsWith('id')
                  ? 'Foto atau pilih struk belanja'
                  : 'Photo or gallery grocery receipt',
              showChevron: true,
              onTap: () {
                Navigator.pop(context);
                onActionSelected(KitchenActionType.scanReceipt);
              },
            ),
            SleraListTile(
              leading: buildIconTile(AppIcons.barcode),
              title: t.scanBarcode,
              subtitle: t.scanBarcodePrompt,
              showChevron: true,
              onTap: () {
                Navigator.pop(context);
                onActionSelected(KitchenActionType.scanBarcode);
              },
            ),
            SleraListTile(
              leading: buildIconTile(AppIcons.mic),
              title: t.voiceItemTitle,
              subtitle: t.voiceItemTapToStart,
              showChevron: true,
              onTap: () {
                Navigator.pop(context);
                onActionSelected(KitchenActionType.voiceAdd);
              },
            ),
            SleraListTile(
              leading: buildIconTile(AppIcons.docText),
              title: t.textBatchAddTitle,
              subtitle: t.textBatchAddSubtitle,
              showChevron: true,
              onTap: () {
                Navigator.pop(context);
                onActionSelected(KitchenActionType.textBatchAdd);
              },
            ),
            SleraListTile(
              leading: buildIconTile(AppIcons.addCircle),
              title: t.shoppingAddItem,
              subtitle: t.pantryAddSheetTitle,
              showChevron: true,
              onTap: () {
                Navigator.pop(context);
                onActionSelected(KitchenActionType.manualAdd);
              },
            ),
          ],
        ),
      ],
    );
  }
}

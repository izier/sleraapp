import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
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
    final theme = Theme.of(context);
    final ext = AppThemeExtension.of(context);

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
        _ActionTile(
          icon: AppIcons.receipt,
          iconColor: theme.colorScheme.primary,
          iconBg: theme.colorScheme.primary.withValues(alpha: 0.14),
          title: t.scanReceipt,
          subtitle: t.receiptStageReading,
          onTap: () {
            Navigator.pop(context);
            onActionSelected(KitchenActionType.scanReceipt);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _ActionTile(
          icon: AppIcons.barcode,
          iconColor: theme.colorScheme.primary,
          iconBg: theme.colorScheme.primary.withValues(alpha: 0.14),
          title: t.scanBarcode,
          subtitle: t.scanBarcodePrompt,
          onTap: () {
            Navigator.pop(context);
            onActionSelected(KitchenActionType.scanBarcode);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _ActionTile(
          icon: AppIcons.mic,
          iconColor: ext.warningText,
          iconBg: ext.warningBg,
          title: t.voiceItemTitle,
          subtitle: t.voiceItemTapToStart,
          onTap: () {
            Navigator.pop(context);
            onActionSelected(KitchenActionType.voiceAdd);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _ActionTile(
          icon: AppIcons.docText,
          iconColor: theme.colorScheme.primary,
          iconBg: theme.colorScheme.primary.withValues(alpha: 0.14),
          title: t.textBatchAddTitle,
          subtitle: t.textBatchAddSubtitle,
          onTap: () {
            Navigator.pop(context);
            onActionSelected(KitchenActionType.textBatchAdd);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _ActionTile(
          icon: AppIcons.addCircle,
          iconColor: theme.colorScheme.primary,
          iconBg: theme.colorScheme.primary.withValues(alpha: 0.14),
          title: t.shoppingAddItem,
          subtitle: t.pantryAddSheetTitle,
          onTap: () {
            Navigator.pop(context);
            onActionSelected(KitchenActionType.manualAdd);
          },
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final AppIconPair icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return SleraCard.filled(
      onTap: onTap,
      borderRadius: AppRadius.lg,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Center(
              child: AppIcon(
                icon,
                color: iconColor,
                size: AppIconSize.nav - 2,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.headline.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption1.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          AppIcon(
            AppIcons.forward,
            color: ext.textTertiary,
            size: AppIconSize.inline,
          ),
        ],
      ),
    );
  }
}

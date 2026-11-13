import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';

enum KitchenActionType {
  scanReceipt,
  scanBarcode,
  voiceAdd,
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
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.kitchenActionHubSubtitle,
          style: AppTypography.subheadline.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _ActionTile(
          icon: CupertinoIcons.doc_text_viewfinder,
          iconColor: theme.colorScheme.primary,
          iconBg: isDark
              ? theme.colorScheme.primary.withValues(alpha: 0.18)
              : AppColors.primarySurface,
          title: t.scanReceipt,
          subtitle: t.receiptStageReading,
          onTap: () {
            Navigator.pop(context);
            onActionSelected(KitchenActionType.scanReceipt);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _ActionTile(
          icon: CupertinoIcons.barcode_viewfinder,
          iconColor: theme.colorScheme.primary,
          iconBg: isDark
              ? theme.colorScheme.primary.withValues(alpha: 0.18)
              : AppColors.primarySurface,
          title: t.scanBarcode,
          subtitle: t.scanBarcodePrompt,
          onTap: () {
            Navigator.pop(context);
            onActionSelected(KitchenActionType.scanBarcode);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _ActionTile(
          icon: CupertinoIcons.mic,
          iconColor: AppColors.secondary,
          iconBg: isDark
              ? AppColors.warningSurfaceDark
              : AppColors.warningSurface,
          title: t.voiceItemTitle,
          subtitle: t.voiceItemTapToStart,
          onTap: () {
            Navigator.pop(context);
            onActionSelected(KitchenActionType.voiceAdd);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _ActionTile(
          icon: CupertinoIcons.plus_circle,
          iconColor: theme.colorScheme.primary,
          iconBg: isDark
              ? theme.colorScheme.primary.withValues(alpha: 0.18)
              : AppColors.primarySurface,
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

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    return Material(
      color: appTheme.surfaceAltColor,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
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
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.headline.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption1.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                CupertinoIcons.chevron_forward,
                color: theme.colorScheme.outlineVariant,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

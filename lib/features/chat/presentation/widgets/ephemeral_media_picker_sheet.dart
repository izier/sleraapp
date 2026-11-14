import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';

class EphemeralMediaPickerSheet extends StatelessWidget {
  const EphemeralMediaPickerSheet({
    super.key,
    required this.isViewOnce,
    this.ephemeralSeconds,
    required this.onSelected,
  });

  final bool isViewOnce;
  final int? ephemeralSeconds;
  final void Function(bool viewOnce, int? seconds) onSelected;

  static Future<void> show(
    BuildContext context, {
    required bool isViewOnce,
    int? ephemeralSeconds,
    required void Function(bool viewOnce, int? seconds) onSelected,
  }) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show<void>(
      context: context,
      title: t.disappearingMediaTitle,
      scrollable: true,
      child: EphemeralMediaPickerSheet(
        isViewOnce: isViewOnce,
        ephemeralSeconds: ephemeralSeconds,
        onSelected: onSelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.ephemeralPickerDesc,
          style: AppTypography.caption1.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        SleraListTile(
          leading: Icon(
            Icons.radio_button_unchecked_rounded,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          title: t.disappearingOff,
          subtitle: t.disappearingOffDesc,
          trailing: (!isViewOnce && ephemeralSeconds == null)
              ? const AppIcon(AppIcons.check, color: AppColors.primary)
              : null,
          onTap: () {
            Navigator.pop(context);
            onSelected(false, null);
          },
        ),
        SleraListTile(
          leading: Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '1',
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: AppColors.textOnPrimary,
                ),
              ),
            ),
          ),
          title: t.viewOnceOption,
          subtitle: t.disappearsImmediately,
          trailing: isViewOnce
              ? const AppIcon(AppIcons.check, color: AppColors.primary)
              : null,
          onTap: () {
            Navigator.pop(context);
            onSelected(true, null);
          },
        ),
        for (final seconds in const [3, 10, 30])
          SleraListTile(
            leading: const AppIcon(AppIcons.timer, color: AppColors.warning),
            title: t.secondsTimerOption(seconds),
            subtitle: t.disappearsAfterSeconds(seconds),
            trailing: ephemeralSeconds == seconds
                ? const AppIcon(AppIcons.check, color: AppColors.primary)
                : null,
            onTap: () {
              Navigator.pop(context);
              onSelected(false, seconds);
            },
          ),
        const SizedBox(height: AppSpacing.sm),
            ],
          );
  }
}

class EphemeralMediaButton extends StatelessWidget {
  const EphemeralMediaButton({
    super.key,
    required this.isViewOnce,
    this.ephemeralSeconds,
    required this.onTap,
  });

  final bool isViewOnce;
  final int? ephemeralSeconds;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isActive = isViewOnce || ephemeralSeconds != null;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : AppColors.overlayMid,
          shape: BoxShape.circle,
          border: Border.all(
            color: isActive ? AppColors.textOnDark : AppColors.textSecondaryDark,
            width: 1.5,
          ),
        ),
        child: Center(
          child: isViewOnce
              ? const Text(
                  '1',
                  style: TextStyle(
                    color: AppColors.textOnDark,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                )
              : (ephemeralSeconds != null
                  ? Text(
                      '${ephemeralSeconds}s',
                      style: const TextStyle(
                        color: AppColors.textOnDark,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : const AppIcon(
                      AppIcons.timer,
                      color: AppColors.textOnDark,
                      size: 18,
                    )),
        ),
      ),
    );
  }
}

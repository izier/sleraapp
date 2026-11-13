import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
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

              ListTile(
                leading: Icon(CupertinoIcons.circle, color: theme.colorScheme.onSurfaceVariant),
                title: Text(t.disappearingOff),
                subtitle: Text(t.disappearingOffDesc),
                trailing: (!isViewOnce && ephemeralSeconds == null)
                    ? const Icon(CupertinoIcons.checkmark_alt, color: AppColors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  onSelected(false, null);
                },
              ),

              ListTile(
                leading: Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text(
                      '1',
                      style: TextStyle(
                        color: AppColors.textOnPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                title: Text(t.viewOnceOption),
                subtitle: Text(t.disappearsImmediately),
                trailing: isViewOnce
                    ? const Icon(CupertinoIcons.checkmark_alt, color: AppColors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  onSelected(true, null);
                },
              ),

              ListTile(
                leading: const Icon(CupertinoIcons.timer, color: AppColors.warning),
                title: Text(t.secondsTimerOption(3)),
                subtitle: Text(t.disappearsAfterSeconds(3)),
                trailing: ephemeralSeconds == 3
                    ? const Icon(CupertinoIcons.checkmark_alt, color: AppColors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  onSelected(false, 3);
                },
              ),

              ListTile(
                leading: const Icon(CupertinoIcons.timer, color: AppColors.warning),
                title: Text(t.secondsTimerOption(10)),
                subtitle: Text(t.disappearsAfterSeconds(10)),
                trailing: ephemeralSeconds == 10
                    ? const Icon(CupertinoIcons.checkmark_alt, color: AppColors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  onSelected(false, 10);
                },
              ),

              ListTile(
                leading: const Icon(CupertinoIcons.timer, color: AppColors.warning),
                title: Text(t.secondsTimerOption(30)),
                subtitle: Text(t.disappearsAfterSeconds(30)),
                trailing: ephemeralSeconds == 30
                    ? const Icon(CupertinoIcons.checkmark_alt, color: AppColors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  onSelected(false, 30);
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
                  : const Icon(
                      CupertinoIcons.timer,
                      color: AppColors.textOnDark,
                      size: 18,
                    )),
        ),
      ),
    );
  }
}

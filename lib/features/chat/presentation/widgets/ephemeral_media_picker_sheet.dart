import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';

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
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      showDragHandle: false,
      builder: (ctx) => EphemeralMediaPickerSheet(
        isViewOnce: isViewOnce,
        ephemeralSeconds: ephemeralSeconds,
        onSelected: onSelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E20) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Single drag handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 4, bottom: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              Text(
                'Disappearing / Ephemeral Media',
                style: AppTypography.title3Emphasized.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose how long the recipient can view or listen to this media.',
                style: AppTypography.caption1.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              ListTile(
                leading: const Icon(CupertinoIcons.circle, color: Colors.grey),
                title: const Text('Off (Keep Permanent)'),
                subtitle: const Text('Recipient can view and replay anytime'),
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
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                title: const Text('1x View Once'),
                subtitle: const Text('Disappears immediately after opening'),
                trailing: isViewOnce
                    ? const Icon(CupertinoIcons.checkmark_alt, color: AppColors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  onSelected(true, null);
                },
              ),

              ListTile(
                leading: const Icon(CupertinoIcons.timer, color: Colors.orange),
                title: const Text('3 Seconds Timer'),
                subtitle: const Text('Disappears 3s after opening'),
                trailing: ephemeralSeconds == 3
                    ? const Icon(CupertinoIcons.checkmark_alt, color: AppColors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  onSelected(false, 3);
                },
              ),

              ListTile(
                leading: const Icon(CupertinoIcons.timer, color: Colors.orange),
                title: const Text('10 Seconds Timer'),
                subtitle: const Text('Disappears 10s after opening'),
                trailing: ephemeralSeconds == 10
                    ? const Icon(CupertinoIcons.checkmark_alt, color: AppColors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  onSelected(false, 10);
                },
              ),

              ListTile(
                leading: const Icon(CupertinoIcons.timer, color: Colors.orange),
                title: const Text('30 Seconds Timer'),
                subtitle: const Text('Disappears 30s after opening'),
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
          ),
        ),
      ),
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
          color: isActive ? AppColors.primary : Colors.black.withValues(alpha: 0.4),
          shape: BoxShape.circle,
          border: Border.all(
            color: isActive ? Colors.white : Colors.white60,
            width: 1.5,
          ),
        ),
        child: Center(
          child: isViewOnce
              ? const Text(
                  '1',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                )
              : (ephemeralSeconds != null
                  ? Text(
                      '${ephemeralSeconds}s',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : const Icon(
                      CupertinoIcons.timer,
                      color: Colors.white,
                      size: 18,
                    )),
        ),
      ),
    );
  }
}

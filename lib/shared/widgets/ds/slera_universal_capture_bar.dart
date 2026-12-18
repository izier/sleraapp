import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Zero-chrome capsule capture bar matching Kalre's `UniversalCaptureBar`.
class SleraUniversalCaptureBar extends StatelessWidget {
  const SleraUniversalCaptureBar({
    super.key,
    this.controller,
    required this.placeholder,
    required this.submitLabel,
    this.onSubmit,
    this.onTapReadOnly,
    this.onTrailingAction,
    this.trailingTooltip,
    this.trailingIcon = AppIcons.camera,
    this.busy = false,
  });

  final TextEditingController? controller;
  final String placeholder;
  final String submitLabel;
  final VoidCallback? onSubmit;
  final VoidCallback? onTapReadOnly;
  final VoidCallback? onTrailingAction;
  final String? trailingTooltip;
  final AppIconPair trailingIcon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isReadOnlyLauncher = controller == null || onTapReadOnly != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      decoration: BoxDecoration(
        color: ext.surfaceElevatedColor,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: ext.borderHairline),
      ),
      child: Row(
        children: [
          AppIcon(
            AppIcons.aiSparkles,
            size: AppIconSize.control,
            color: ext.primaryText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: isReadOnlyLauncher
                ? InkWell(
                    borderRadius: AppRadius.pillRadius,
                    onTap: busy ? null : (onTapReadOnly ?? onSubmit),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        placeholder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.subheadline.copyWith(
                          color: ext.textTertiary,
                        ),
                      ),
                    ),
                  )
                : TextField(
                    controller: controller,
                    enabled: !busy,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSubmit?.call(),
                    style: AppTypography.subheadline.copyWith(
                      color: ext.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: placeholder,
                      hintStyle: AppTypography.subheadline.copyWith(
                        color: ext.textTertiary,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
          ),
          if (onTrailingAction != null) ...[
            const SizedBox(width: 6),
            _CircleActionButton(
              icon: trailingIcon,
              tooltip: trailingTooltip ?? submitLabel,
              backgroundColor: ext.surfaceAltColor,
              iconColor: ext.textPrimary,
              borderColor: ext.borderHairline,
              onTap: busy ? null : onTrailingAction,
            ),
          ],
          const SizedBox(width: 6),
          _CircleActionButton(
            icon: AppIcons.forward,
            tooltip: submitLabel,
            backgroundColor: AppColors.primary,
            iconColor: AppColors.white,
            onTap: busy ? null : (onSubmit ?? onTapReadOnly),
          ),
        ],
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.icon,
    required this.tooltip,
    required this.backgroundColor,
    required this.iconColor,
    this.borderColor,
    this.onTap,
  });

  final AppIconPair icon;
  final String tooltip;
  final Color backgroundColor;
  final Color iconColor;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: backgroundColor,
          shape: CircleBorder(
            side: borderColor != null
                ? BorderSide(color: borderColor!)
                : BorderSide.none,
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Center(
                child: AppIcon(icon, size: 18, color: iconColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

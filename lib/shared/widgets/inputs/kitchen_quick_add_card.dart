import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/tokens/app_typography.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../buttons/slera_icon_button.dart';
import '../loading/loading_widgets.dart';

class KitchenQuickAddCard extends StatelessWidget {
  const KitchenQuickAddCard({
    super.key,
    required this.title,
    required this.primaryController,
    required this.primaryHint,
    required this.buttonLabel,
    required this.buttonIcon,
    required this.onAdd,
    this.secondaryController,
    this.secondaryHint,
    this.onVoiceInput,
    this.voiceTooltip,
    this.isAdding = false,
  });

  final String title;
  final TextEditingController primaryController;
  final String primaryHint;
  final TextEditingController? secondaryController;
  final String? secondaryHint;
  final String buttonLabel;
  final IconData buttonIcon;
  final VoidCallback onAdd;
  final VoidCallback? onVoiceInput;
  final String? voiceTooltip;
  final bool isAdding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: AppRadius.cardRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: AppTypography.headline)),
                if (onVoiceInput != null)
                  SleraIconButton.tonal(
                    tooltip: voiceTooltip,
                    onPressed: isAdding ? null : onVoiceInput,
                    icon: CupertinoIcons.mic,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.base),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: primaryController,
                    style: AppTypography.subheadline,
                    textInputAction: secondaryController == null
                        ? TextInputAction.done
                        : TextInputAction.next,
                    onSubmitted: (_) {
                      if (secondaryController == null) onAdd();
                    },
                    decoration: InputDecoration(
                      hintText: primaryHint,
                      hintStyle: AppTypography.subheadline.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      prefixIcon: Icon(buttonIcon),
                    ),
                  ),
                ),
                if (secondaryController != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: secondaryController,
                      style: AppTypography.subheadline,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => onAdd(),
                      decoration: InputDecoration(
                        hintText: secondaryHint,
                        hintStyle: AppTypography.subheadline.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.base),
            FilledButton.icon(
              onPressed: isAdding ? null : onAdd,
              icon: isAdding
                  ? const AppleSmallLoadingIndicator()
                  : Icon(buttonIcon),
              label: Text(
                buttonLabel,
                style: AppTypography.subheadlineEmphasized,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

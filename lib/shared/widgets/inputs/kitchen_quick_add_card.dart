import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../buttons/slera_button.dart';
import '../buttons/slera_icon_button.dart';
import '../layout/slera_card.dart';
import 'app_text_field.dart';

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
  final AppIconPair buttonIcon;
  final VoidCallback onAdd;
  final VoidCallback? onVoiceInput;
  final String? voiceTooltip;
  final bool isAdding;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return SleraCard.elevated(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.headline.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
              ),
              if (onVoiceInput != null)
                SleraIconButton.tonal(
                  tooltip: voiceTooltip,
                  onPressed: isAdding ? null : onVoiceInput,
                  appIcon: AppIcons.mic,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.base),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: AppTextField(
                  controller: primaryController,
                  hintText: primaryHint,
                  prefixAppIcon: buttonIcon,
                  textInputAction: secondaryController == null
                      ? TextInputAction.done
                      : TextInputAction.next,
                  onSubmitted: (_) {
                    if (secondaryController == null) onAdd();
                  },
                ),
              ),
              if (secondaryController != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: AppTextField(
                    controller: secondaryController,
                    hintText: secondaryHint,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => onAdd(),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.base),
          SleraButton.filled(
            label: buttonLabel,
            icon: AppIcon(buttonIcon),
            isLoading: isAdding,
            width: double.infinity,
            onPressed: isAdding ? null : onAdd,
          ),
        ],
      ),
    );
  }
}

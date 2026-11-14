import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';

class ChatDeleteModal extends StatelessWidget {
  const ChatDeleteModal({
    super.key,
    required this.onDeleteForEveryone,
    required this.onDeleteForMe,
    this.title,
    this.message,
    this.showDeleteForEveryone = true,
  });

  final VoidCallback onDeleteForEveryone;
  final VoidCallback onDeleteForMe;
  final String? title;
  final String? message;
  final bool showDeleteForEveryone;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onDeleteForEveryone,
    required VoidCallback onDeleteForMe,
    String? title,
    String? message,
    bool showDeleteForEveryone = true,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      useRootNavigator: true,
      scrollable: false,
      child: ChatDeleteModal(
        onDeleteForEveryone: onDeleteForEveryone,
        onDeleteForMe: onDeleteForMe,
        title: title,
        message: message,
        showDeleteForEveryone: showDeleteForEveryone,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    final resolvedTitle = title ?? t.chatDeleteChat;
    final resolvedMessage = message ?? t.chatDeleteChatConfirm;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [

          // Header icon
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: AppIcon(
                  AppIcons.delete,
                  color: AppColors.error,
                  size: 26,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Title
          Text(
            resolvedTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          // Description
          Text(
            resolvedMessage,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Action 1: Delete for Everyone
          if (showDeleteForEveryone) ...[
            SleraButton(
              label: t.chatDeleteForEveryone,
              variant: SleraButtonVariant.destructive,
              icon: const AppIcon(
                AppIcons.delete,
                size: 18,
                color: AppColors.textOnPrimary,
              ),
              width: double.infinity,
              onPressed: () {
                Navigator.of(context).pop();
                onDeleteForEveryone();
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],

          // Action 2: Delete for Me
          SleraButton.outlined(
            label: t.chatDeleteForMe,
            icon: AppIcon(
              AppIcons.eyeSlash,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            width: double.infinity,
            onPressed: () {
              Navigator.of(context).pop();
              onDeleteForMe();
            },
          ),
          const SizedBox(height: AppSpacing.xs),

          // Action 3: Cancel
          SleraButton.ghost(
            label: t.cancel,
            width: double.infinity,
            foregroundColor: theme.colorScheme.onSurfaceVariant,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
  }
}

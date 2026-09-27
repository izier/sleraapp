import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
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
              child: const Icon(
                CupertinoIcons.trash,
                color: AppColors.error,
                size: 26,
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
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.textOnPrimary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              icon: const Icon(CupertinoIcons.trash, size: 18),
              label: Text(
                t.chatDeleteForEveryone,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                onDeleteForEveryone();
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],

          // Action 2: Delete for Me
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.onSurface,
              side: BorderSide(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.8),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
            icon: Icon(
              CupertinoIcons.eye_slash,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            label: Text(
              t.chatDeleteForMe,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
            ),
            onPressed: () {
              Navigator.of(context).pop();
              onDeleteForMe();
            },
          ),
          const SizedBox(height: AppSpacing.xs),

          // Action 3: Cancel
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.onSurfaceVariant,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: Text(
              t.cancel,
              style: const TextStyle(fontSize: 15),
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
  }
}

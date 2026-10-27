import 'dart:io' show Platform;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../../app/theme/tokens/app_radius.dart';

class AdaptiveDialog extends StatelessWidget {
  const AdaptiveDialog({
    super.key,
    required this.title,
    this.content,
    this.contentWidget,
    required this.actions,
  }) : assert(
         content != null || contentWidget != null,
         'Either content or contentWidget must be provided',
       );

  final String title;
  final String? content;
  final Widget? contentWidget;
  final List<AdaptiveDialogAction> actions;

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    String? content,
    Widget? contentWidget,
    required List<AdaptiveDialogAction> actions,
    bool barrierDismissible = true,
    bool useRootNavigator = true,
  }) {
    final isIOS = !kIsWeb && Platform.isIOS;
    if (isIOS) {
      return showCupertinoDialog<T>(
        context: context,
        useRootNavigator: useRootNavigator,
        barrierDismissible: barrierDismissible,
        builder: (dialogContext) => AdaptiveDialog(
          title: title,
          content: content,
          contentWidget: contentWidget,
          actions: actions,
        ),
      );
    }
    return showDialog<T>(
      context: context,
      useRootNavigator: useRootNavigator,
      barrierDismissible: barrierDismissible,
      builder: (dialogContext) => AdaptiveDialog(
        title: title,
        content: content,
        contentWidget: contentWidget,
        actions: actions,
      ),
    );
  }

  /// Convenience helper for standard binary confirmation dialogs (e.g. Delete, Cancel, Log out).
  static Future<bool?> showConfirmation({
    required BuildContext context,
    required String title,
    required String message,
    String? confirmText,
    String? cancelText,
    String? confirmLabel,
    String? cancelLabel,
    bool isDestructive = false,
    bool barrierDismissible = true,
  }) {
    final effectiveConfirm = confirmText ?? confirmLabel ?? 'Confirm';
    final effectiveCancel = cancelText ?? cancelLabel ?? 'Cancel';
    return show<bool>(
      context,
      title: title,
      content: message,
      barrierDismissible: barrierDismissible,
      actions: [
        AdaptiveDialogAction(
          onAction: (dialogContext) =>
              Navigator.of(dialogContext, rootNavigator: true).pop(false),
          child: Text(effectiveCancel),
        ),
        AdaptiveDialogAction(
          isDestructive: isDestructive,
          isDefault: !isDestructive,
          onAction: (dialogContext) =>
              Navigator.of(dialogContext, rootNavigator: true).pop(true),
          child: Text(effectiveConfirm),
        ),
      ],
    );
  }

  /// Convenience helper for simple informational / alert dialogs with a single action.
  static Future<void> showAlert({
    required BuildContext context,
    required String title,
    required String message,
    String buttonText = 'OK',
    bool barrierDismissible = true,
  }) {
    return show<void>(
      context,
      title: title,
      content: message,
      barrierDismissible: barrierDismissible,
      actions: [
        AdaptiveDialogAction(
          isDefault: true,
          onAction: (dialogContext) =>
              Navigator.of(dialogContext, rootNavigator: true).pop(),
          child: Text(buttonText),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isIOS = !kIsWeb && Platform.isIOS;
    final body = contentWidget ?? Text(content ?? '');

    if (isIOS) {
      return CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: body,
        ),
        actions: actions,
      );
    }

    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(title),
      content: body,
      actions: actions,
      shape:
          theme.dialogTheme.shape ??
          const RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
      backgroundColor: theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface,
    );
  }
}

class AdaptiveDialogAction extends StatelessWidget {
  const AdaptiveDialogAction({
    super.key,
    required this.child,
    this.onPressed,
    this.onAction,
    this.isDestructive = false,
    this.isDefault = false,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final void Function(BuildContext dialogContext)? onAction;
  final bool isDestructive;
  final bool isDefault;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = onAction != null
        ? () => onAction!(context)
        : (onPressed ?? () => Navigator.of(context, rootNavigator: true).pop());

    final isIOS = !kIsWeb && Platform.isIOS;

    if (isIOS) {
      return CupertinoDialogAction(
        onPressed: effectiveOnPressed,
        isDestructiveAction: isDestructive,
        isDefaultAction: isDefault,
        child: child,
      );
    }

    final theme = Theme.of(context);
    final errorColor = theme.colorScheme.error;

    final neutralColor = theme.colorScheme.onSurfaceVariant;
    final primaryColor = theme.colorScheme.primary;

    return TextButton(
      onPressed: effectiveOnPressed,
      style: TextButton.styleFrom(
        foregroundColor: isDestructive
            ? errorColor
            : (isDefault ? primaryColor : neutralColor),
        textStyle: TextStyle(
          fontWeight: isDefault ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      child: child,
    );
  }
}

import 'dart:io' show Platform;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../buttons/slera_button.dart';
import '../ds/slera_liquid_glass.dart';
import '../layout/slera_breakpoints.dart';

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
    final reduceMotion = AppAnimations.isReducedMotion(context);
    return showGeneralDialog<T>(
      context: context,
      useRootNavigator: useRootNavigator,
      barrierDismissible: barrierDismissible,
      barrierLabel:
          MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: AppColors.black.withValues(alpha: 0.34),
      transitionDuration: reduceMotion ? Duration.zero : AppAnimations.medium,
      pageBuilder: (dialogContext, _, _) => AdaptiveDialog(
        title: title,
        content: content,
        contentWidget: contentWidget,
        actions: actions,
      ),
      transitionBuilder: (context, animation, _, dialogChild) {
        if (reduceMotion) return dialogChild;
        final curved = CurvedAnimation(
          parent: animation,
          curve: AppAnimations.springCurve,
          reverseCurve: AppAnimations.exit,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: dialogChild,
          ),
        );
      },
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
          padding: const EdgeInsets.only(top: AppSpacing.xs6),
          child: body,
        ),
        actions: actions,
      );
    }

    final ext = AppThemeExtension.of(context);
    final isMini = SleraBreakpoints.of(context).isMini;
    final horizontalInset = isMini ? AppSpacing.md : AppSpacing.lg;
    final verticalInset = isMini ? AppSpacing.md20 : AppSpacing.lg;
    final innerHorizontal = isMini ? AppSpacing.md : AppSpacing.lg;
    final innerVertical = isMini ? AppSpacing.md20 : AppSpacing.lg;

    return Dialog(
      backgroundColor: AppColors.transparent,
      surfaceTintColor: AppColors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(
        horizontal: horizontalInset,
        vertical: verticalInset,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: SleraBreakpoints.dialogMaxWidth,
        ),
        child: SleraLiquidGlass(
          heavyFrost: true,
          borderRadius: BorderRadius.circular(AppRadius.sheet),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: innerHorizontal,
              vertical: innerVertical,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: AppTypography.title3Emphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: DefaultTextStyle.merge(
                      style: AppTypography.subheadline.copyWith(
                        color: ext.textSecondary,
                      ),
                      child: body,
                    ),
                  ),
                ),
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  SleraDialogActionBar(actions: actions),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lays out 1–2 modal actions in a balanced horizontal capsule row instead of
/// wrapping into Material's right-aligned vertical `OverflowBar`, and stacks
/// 3+ actions evenly across full width.
class SleraDialogActionBar extends StatelessWidget {
  const SleraDialogActionBar({super.key, required this.actions});

  final List<AdaptiveDialogAction> actions;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();

    if (actions.length == 1) {
      return SizedBox(
        width: double.infinity,
        child: _MaterialDialogActionButton(action: actions.first),
      );
    }

    if (actions.length == 2) {
      final first = actions[0];
      final second = actions[1];
      return LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.hasBoundedWidth && constraints.maxWidth < 220) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _MaterialDialogActionButton(action: first),
                const SizedBox(height: AppSpacing.sm),
                _MaterialDialogActionButton(action: second),
              ],
            );
          }
          return Row(
            children: [
              Expanded(
                flex: first.flexWeight(peer: second),
                child: _MaterialDialogActionButton(action: first),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: second.flexWeight(peer: first),
                child: _MaterialDialogActionButton(action: second),
              ),
            ],
          );
        },
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          _MaterialDialogActionButton(action: actions[i]),
        ],
      ],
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

  VoidCallback resolveOnPressed(BuildContext context) {
    if (onAction != null) return () => onAction!(context);
    return onPressed ?? () => Navigator.of(context, rootNavigator: true).pop();
  }

  /// Gives longer primary labels (`Create New Kitchen`) slightly more width
  /// than short secondary labels (`Cancel`) so text fits cleanly on one line.
  int flexWeight({required AdaptiveDialogAction peer}) {
    final myLen = _extractTextLength(child);
    final peerLen = _extractTextLength(peer.child);
    if (myLen > 12 && peerLen > 0 && myLen > peerLen + 4) {
      return 3;
    }
    if (peerLen > 12 && myLen > 0 && peerLen > myLen + 4) {
      return 2;
    }
    return 1;
  }

  static int _extractTextLength(Widget widget) {
    if (widget is Text) {
      return widget.data?.length ?? widget.textSpan?.toPlainText().length ?? 0;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = resolveOnPressed(context);
    final isIOS = !kIsWeb && Platform.isIOS;

    if (isIOS) {
      return CupertinoDialogAction(
        onPressed: effectiveOnPressed,
        isDestructiveAction: isDestructive,
        isDefaultAction: isDefault,
        child: child,
      );
    }

    return _MaterialDialogActionButton(action: this);
  }
}

class _MaterialDialogActionButton extends StatelessWidget {
  const _MaterialDialogActionButton({required this.action});

  final AdaptiveDialogAction action;

  @override
  Widget build(BuildContext context) {
    final onPressed = action.resolveOnPressed(context);
    final variant = action.isDestructive
        ? SleraButtonVariant.destructive
        : (action.isDefault
              ? SleraButtonVariant.filled
              : SleraButtonVariant.outlined);
    final labelText = action.child is Text
        ? ((action.child as Text).data ??
              (action.child as Text).textSpan?.toPlainText())
        : null;

    final isMini = SleraBreakpoints.of(context).isMini;
    return SleraButton(
      onPressed: onPressed,
      variant: variant,
      size: SleraButtonSize.regular,
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMini ? AppSpacing.base : AppSpacing.md,
      ),
      semanticLabel: labelText,
      child: FittedBox(fit: BoxFit.scaleDown, child: action.child),
    );
  }
}

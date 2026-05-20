import 'package:flutter/material.dart';

import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.scrollable = true,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final bool scrollable;

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required Widget child,
    List<Widget>? actions,
    bool scrollable = true,
    bool isScrollControlled = true,
    bool useNavbarPadding = false,
    bool useRootNavigator = true,
  }) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);

    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: useRootNavigator || useNavbarPadding,
      isScrollControlled: isScrollControlled,
      showDragHandle: true,
      useSafeArea: true,
      backgroundColor: theme.bottomSheetTheme.modalBackgroundColor ??
          theme.colorScheme.surface,
      constraints: BoxConstraints(
        maxHeight: media.size.height * 0.9,
      ),
      shape: theme.bottomSheetTheme.shape ??
          const RoundedRectangleBorder(
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
          ),
      builder: (context) => AppBottomSheet(
        title: title,
        actions: actions,
        scrollable: scrollable,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom;
    final safeBottom = media.padding.bottom;

    Widget sheetChild = child;
    if (scrollable) {
      sheetChild = Flexible(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: child,
        ),
      );
    }

    final content = Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        0,
        AppSpacing.screenPadding,
        bottomInset > 0 ? AppSpacing.md : AppSpacing.screenPadding + safeBottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.title2Emphasized,
                ),
              ),
              ...?actions,
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          sheetChild,
        ],
      ),
    );

    return SafeArea(
      top: false,
      bottom: false,
      child: AnimatedPadding(
        duration: AppAnimations.medium,
        curve: AppAnimations.decelerate,
        padding: EdgeInsets.only(bottom: bottomInset),
        child: content,
      ),
    );
  }
}

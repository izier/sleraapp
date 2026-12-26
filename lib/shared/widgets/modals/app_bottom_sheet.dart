import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../l10n/app_localizations.dart';
import '../buttons/slera_icon_button.dart';
import '../ds/slera_liquid_glass.dart';
import '../layout/slera_breakpoints.dart';
import '../layout/slera_grouped_section.dart';

class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    this.title,
    this.titleWidget,
    required this.child,
    this.actions,
    this.scrollable = true,
    this.contentPadding,
    this.showCloseButton = false,
    this.isDesktopDialog = false,
  });

  final String? title;
  final Widget? titleWidget;
  final Widget child;
  final List<Widget>? actions;
  final bool scrollable;
  final EdgeInsetsGeometry? contentPadding;
  final bool showCloseButton;
  final bool isDesktopDialog;

  static Future<T?> show<T>({
    required BuildContext context,
    String? title,
    Widget? titleWidget,
    required Widget child,
    List<Widget>? actions,
    bool scrollable = true,
    bool isScrollControlled = true,
    bool useNavbarPadding = false,
    bool useRootNavigator = true,
    bool showDragHandle = true,
    double? maxHeightFactor,
    EdgeInsetsGeometry? contentPadding,
  }) {
    final ext = AppThemeExtension.of(context);
    final size = MediaQuery.sizeOf(context);
    final maxFactor = maxHeightFactor ?? 0.9;
    final isDesktop = SleraBreakpoints.isDesktop(size.width);
    final isMediumUp = SleraBreakpoints.isMediumUp(size.width);

    if (isDesktop) {
      final reduceMotion = AppAnimations.isReducedMotion(context);
      return showGeneralDialog<T>(
        context: context,
        useRootNavigator: useRootNavigator || useNavbarPadding,
        barrierDismissible: true,
        barrierLabel:
            MaterialLocalizations.of(context).modalBarrierDismissLabel,
        barrierColor: AppColors.black.withValues(alpha: 0.36),
        transitionDuration: reduceMotion
            ? Duration.zero
            : AppAnimations.medium,
        pageBuilder: (dialogContext, _, _) {
          return Dialog(
            backgroundColor: AppColors.transparent,
            surfaceTintColor: AppColors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 520.0,
                maxHeight: size.height * maxFactor,
              ),
              child: SleraLiquidGlass(
                heavyFrost: true,
                borderRadius: BorderRadius.circular(AppRadius.sheet),
                child: AppBottomSheet(
                  title: title,
                  titleWidget: titleWidget,
                  actions: actions,
                  scrollable: scrollable,
                  contentPadding: contentPadding,
                  showCloseButton: true,
                  isDesktopDialog: true,
                  child: child,
                ),
              ),
            ),
          );
        },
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

    final reduceMotionMobile = AppAnimations.isReducedMotion(context);
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: useRootNavigator || useNavbarPadding,
      isScrollControlled: isScrollControlled,
      showDragHandle: false,
      useSafeArea: false,
      sheetAnimationStyle: reduceMotionMobile
          ? const AnimationStyle(duration: Duration.zero, reverseDuration: Duration.zero)
          : const AnimationStyle(
              duration: AppAnimations.medium,
              reverseDuration: AppAnimations.base,
              curve: AppAnimations.springCurve,
              reverseCurve: AppAnimations.exit,
            ),
      barrierColor: AppColors.black.withValues(alpha: 0.34),
      backgroundColor: AppColors.transparent,
      elevation: 0,
      constraints: BoxConstraints(
        maxHeight: size.height * maxFactor,
        maxWidth: isMediumUp
            ? SleraBreakpoints.bottomSheetMaxWidth + 20
            : double.infinity,
      ),
      builder: (sheetContext) {
        final safeBottom = MediaQuery.paddingOf(sheetContext).bottom;
        final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                Navigator.of(sheetContext).maybePop(),
          },
          child: Focus(
            autofocus: true,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                12,
                12,
                12,
                bottomInset > 0
                    ? bottomInset + 12
                    : (safeBottom > 0 ? safeBottom + 8 : 12),
              ),
              child: SleraLiquidGlass(
                heavyFrost: true,
                borderRadius: BorderRadius.circular(AppRadius.sheet),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (showDragHandle)
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 4),
                        child: Center(
                          child: Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: ext.textTertiary.withValues(alpha: 0.35),
                              borderRadius: AppRadius.pillRadius,
                            ),
                          ),
                        ),
                      ),
                    Flexible(
                      child: AppBottomSheet(
                        title: title,
                        titleWidget: titleWidget,
                        actions: actions,
                        scrollable: scrollable,
                        contentPadding: contentPadding,
                        showCloseButton: true,
                        child: child,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Standardized camera / gallery source picker for entire application.
  static Future<ImageSource?> showImageSourcePicker(
    BuildContext context, {
    String title = 'Choose Source',
    bool includeVideo = false,
    VoidCallback? onRemove,
  }) {
    final t = AppLocalizations.of(context);
    final recordVideoLabel = t?.recordVideo ?? 'Record Video';
    final takePhotoLabel = t?.takePhoto ?? 'Take Photo';
    final chooseGalleryLabel = t?.pickFromGallery ?? 'Choose from Gallery';
    final removePhotoLabel = t?.removePhoto ?? 'Remove Photo';

    return show<ImageSource?>(
      context: context,
      title: title,
      scrollable: true,
      child: Builder(
        builder: (sheetContext) => SleraGroupedSection(
          children: [
            SleraListTile(
              title: includeVideo ? recordVideoLabel : takePhotoLabel,
              leadingIcon: includeVideo ? AppIcons.videocam : AppIcons.camera,
              showChevron: true,
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            SleraListTile(
              title: chooseGalleryLabel,
              leadingIcon: AppIcons.gallery,
              showChevron: true,
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            if (onRemove != null)
              SleraListTile(
                title: removePhotoLabel,
                leadingIcon: AppIcons.delete,
                destructive: true,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onRemove();
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Standardized Pantry-style options action sheet built with [SleraListTile]
  /// rows inside [AppBottomSheet.show], always dismissing via the sheet's own
  /// [BuildContext] before invoking [SleraActionSheetItem.onTap].
  static Future<void> showActionMenu({
    required BuildContext context,
    String? title,
    required List<SleraActionSheetItem> items,
    bool useNavbarPadding = true,
  }) {
    if (items.isEmpty) return Future<void>.value();
    final t = AppLocalizations.of(context);

    return show<void>(
      context: context,
      title: title ?? t?.menu ?? 'Menu',
      useNavbarPadding: useNavbarPadding,
      child: Builder(
        builder: (menuContext) {
          final ext = AppThemeExtension.of(menuContext);
          final isDark = Theme.of(menuContext).brightness == Brightness.dark;
          return SleraGroupedSection(
            dividerIndent: 68,
            children: [
              for (var i = 0; i < items.length; i++)
                Builder(
                  builder: (_) {
                    final item = items[i];
                    final hasCustomColor = item.iconColor != null;
                    final effectiveColor = item.destructive
                        ? ext.errorText
                        : (item.iconColor ?? ext.textPrimary);
                    final tileBg = item.destructive
                        ? ext.errorBg
                        : (hasCustomColor
                            ? item.iconColor!
                                .withValues(alpha: isDark ? 0.18 : 0.12)
                            : ext.surfaceAltColor);
                    Widget? leading;
                    if (item.appIcon != null) {
                      leading = Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: tileBg,
                          borderRadius: AppRadius.mdRadius,
                        ),
                        child: Center(
                          child: AppIcon(
                            item.appIcon!,
                            selected: item.selected,
                            size: AppIconSize.control,
                            color: effectiveColor,
                          ),
                        ),
                      );
                    } else if (item.svgAsset != null) {
                      leading = Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: tileBg,
                          borderRadius: AppRadius.mdRadius,
                        ),
                        child: Center(
                          child: AppIcon.svg(
                            item.svgAsset!,
                            size: AppIconSize.control,
                            color: effectiveColor,
                          ),
                        ),
                      );
                    } else if (item.iconData != null) {
                      leading = Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: tileBg,
                          borderRadius: AppRadius.mdRadius,
                        ),
                        child: Center(
                          child: Icon(
                            item.iconData,
                            size: AppIconSize.control,
                            color: effectiveColor,
                          ),
                        ),
                      );
                    }

                    return SleraListTile(
                      title: item.title,
                      subtitle: item.subtitle,
                      leading: leading,
                      trailing: item.trailing,
                      showChevron: item.trailing == null,
                      destructive: item.destructive,
                      enabled: item.enabled,
                      onTap: !item.enabled
                          ? null
                          : () {
                              Navigator.of(menuContext).pop();
                              item.onTap?.call();
                            },
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    Widget sheetChild = child;
    if (scrollable) {
      sheetChild = Flexible(
        child: RepaintBoundary(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: child,
          ),
        ),
      );
    } else {
      sheetChild = Flexible(
        fit: FlexFit.loose,
        child: RepaintBoundary(child: child),
      );
    }

    final hasHeader =
        (title != null && title!.isNotEmpty) ||
        titleWidget != null ||
        (actions != null && actions!.isNotEmpty) ||
        showCloseButton;

    final defaultPadding = isDesktopDialog
        ? EdgeInsets.fromLTRB(
            22,
            18,
            22,
            bottomInset > 0 ? 18 : 22,
          )
        : const EdgeInsets.fromLTRB(
            18,
            8,
            18,
            22,
          );

    final resolvedPadding = contentPadding ?? defaultPadding;
    final usesZeroHorizontalPadding =
        contentPadding != null && resolvedPadding.horizontal == 0;

    final headerWidget = hasHeader
        ? Padding(
            padding: usesZeroHorizontalPadding
                ? EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    isDesktopDialog ? AppSpacing.md : 0,
                    AppSpacing.screenPadding,
                    AppSpacing.lg,
                  )
                : const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Row(
              children: [
                if (titleWidget != null)
                  Expanded(child: titleWidget!)
                else if (title != null && title!.isNotEmpty)
                  Expanded(
                    child: Text(
                      title!,
                      style: AppTypography.title2Emphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                if (actions != null && actions!.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.sm),
                  ...actions!,
                ],
                if (showCloseButton) ...[
                  SizedBox(
                    width: (actions != null && actions!.isNotEmpty)
                        ? AppSpacing.xs
                        : AppSpacing.sm,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: ext.surfaceAltColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: ext.borderHairline),
                    ),
                    child: SleraIconButton.ghost(
                      appIcon: AppIcons.close,
                      size: SleraIconButtonSize.small,
                      iconColor: ext.textPrimary,
                      tooltip:
                          MaterialLocalizations.of(context).closeButtonTooltip,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ],
            ),
          )
        : null;

    final content = Padding(
      padding: resolvedPadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?headerWidget,
          sheetChild,
        ],
      ),
    );

    return SafeArea(
      top: false,
      bottom: false,
      child: content,
    );
  }
}

/// Option descriptor for [AppBottomSheet.showActionMenu].
class SleraActionSheetItem {
  const SleraActionSheetItem({
    required this.title,
    this.subtitle,
    this.appIcon,
    this.selected = false,
    this.svgAsset,
    this.iconData,
    this.iconColor,
    this.trailing,
    this.destructive = false,
    this.enabled = true,
    this.showDividerBefore = false,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final AppIconPair? appIcon;
  final bool selected;
  final String? svgAsset;
  final IconData? iconData;
  final Color? iconColor;
  final Widget? trailing;
  final bool destructive;
  final bool enabled;
  final bool showDividerBefore;
  final VoidCallback? onTap;
}

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../l10n/app_localizations.dart';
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
  });

  final String? title;
  final Widget? titleWidget;
  final Widget child;
  final List<Widget>? actions;
  final bool scrollable;
  final EdgeInsetsGeometry? contentPadding;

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
    final height = MediaQuery.sizeOf(context).height;
    final maxFactor = maxHeightFactor ?? 0.9;

    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: useRootNavigator || useNavbarPadding,
      isScrollControlled: isScrollControlled,
      showDragHandle: showDragHandle,
      useSafeArea: true,
      backgroundColor: ext.cardColor,
      constraints: BoxConstraints(maxHeight: height * maxFactor),
      shape: Theme.of(context).bottomSheetTheme.shape ?? SleraShapes.sheet(),
      builder: (context) => AppBottomSheet(
        title: title,
        titleWidget: titleWidget,
        actions: actions,
        scrollable: scrollable,
        contentPadding: contentPadding,
        child: child,
      ),
    );
  }

  /// Standardized camera / gallery source picker for entire application.
  static Future<ImageSource?> showImageSourcePicker(
    BuildContext context, {
    String title = 'Choose Source',
    bool includeVideo = false,
    VoidCallback? onRemove,
  }) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context);
    final recordVideoLabel = t?.recordVideo ?? 'Record Video';
    final takePhotoLabel = t?.takePhoto ?? 'Take Photo';
    final chooseGalleryLabel = t?.pickFromGallery ?? 'Choose from Gallery';
    final removePhotoLabel = t?.removePhoto ?? 'Remove Photo';

    return show<ImageSource?>(
      context: context,
      title: title,
      scrollable: false,
      child: Builder(
        builder: (sheetContext) => SleraGroupedSection(
          children: [
            SleraListTile(
              title: includeVideo ? recordVideoLabel : takePhotoLabel,
              leadingIcon: includeVideo ? AppIcons.videocam : AppIcons.camera,
              leadingTone: ext.primaryText,
              showChevron: true,
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            SleraListTile(
              title: chooseGalleryLabel,
              leadingIcon: AppIcons.gallery,
              leadingTone: ext.primaryText,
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
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0 && items[i].showDividerBefore)
                  Divider(
                    height: AppSpacing.md,
                    thickness: 0.5,
                    color: ext.dividerColor,
                  ),
                Builder(
                  builder: (_) {
                    final item = items[i];
                    final effectiveColor =
                        item.iconColor ??
                        (item.destructive ? ext.errorText : ext.textPrimary);
                    Widget? leading;
                    if (item.appIcon != null) {
                      leading = AppIcon(
                        item.appIcon!,
                        selected: item.selected,
                        size: AppIconSize.control,
                        color: effectiveColor,
                      );
                    } else if (item.svgAsset != null) {
                      leading = AppIcon.svg(
                        item.svgAsset!,
                        size: AppIconSize.control,
                        color: effectiveColor,
                      );
                    } else if (item.iconData != null) {
                      leading = Icon(
                        item.iconData,
                        size: AppIconSize.control,
                        color: effectiveColor,
                      );
                    }

                    return SleraListTile(
                      contentPadding: EdgeInsets.zero,
                      title: item.title,
                      subtitle: item.subtitle,
                      leading: leading,
                      trailing: item.trailing,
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
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    Widget sheetChild = child;
    if (scrollable) {
      sheetChild = Flexible(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: child,
        ),
      );
    } else {
      sheetChild = Flexible(fit: FlexFit.loose, child: child);
    }

    final hasHeader =
        (title != null && title!.isNotEmpty) ||
        titleWidget != null ||
        (actions != null && actions!.isNotEmpty);

    final defaultPadding = EdgeInsets.fromLTRB(
      AppSpacing.screenPadding,
      0,
      AppSpacing.screenPadding,
      bottomInset > 0 ? AppSpacing.md : AppSpacing.screenPadding + safeBottom,
    );

    final resolvedPadding = contentPadding ?? defaultPadding;
    final usesZeroHorizontalPadding =
        contentPadding != null && resolvedPadding.horizontal == 0;

    final headerWidget = hasHeader
        ? Padding(
            padding: usesZeroHorizontalPadding
                ? const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    0,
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
                ...?actions,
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
      child: AnimatedPadding(
        duration: AppAnimations.medium,
        curve: AppAnimations.decelerate,
        padding: EdgeInsets.only(bottom: bottomInset),
        child: content,
      ),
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

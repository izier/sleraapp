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
      child: SleraGroupedSection(
        children: [
          SleraListTile(
            title: includeVideo ? recordVideoLabel : takePhotoLabel,
            leadingIcon: includeVideo ? AppIcons.videocam : AppIcons.camera,
            leadingTone: ext.primaryText,
            showChevron: true,
            onTap: () => Navigator.of(context).pop(ImageSource.camera),
          ),
          SleraListTile(
            title: chooseGalleryLabel,
            leadingIcon: AppIcons.gallery,
            leadingTone: ext.primaryText,
            showChevron: true,
            onTap: () => Navigator.of(context).pop(ImageSource.gallery),
          ),
          if (onRemove != null)
            SleraListTile(
              title: removePhotoLabel,
              leadingIcon: AppIcons.delete,
              destructive: true,
              onTap: () {
                Navigator.of(context).pop();
                onRemove();
              },
            ),
        ],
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

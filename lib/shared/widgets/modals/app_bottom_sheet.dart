import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../l10n/app_localizations.dart';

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
    final theme = Theme.of(context);
    final height = MediaQuery.sizeOf(context).height;
    final maxFactor = maxHeightFactor ?? 0.9;

    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: useRootNavigator || useNavbarPadding,
      isScrollControlled: isScrollControlled,
      showDragHandle: showDragHandle,
      useSafeArea: true,
      backgroundColor: theme.colorScheme.surface,
      constraints: BoxConstraints(maxHeight: height * maxFactor),
      shape:
          theme.bottomSheetTheme.shape ??
          const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl),
            ),
          ),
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
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context);
    final recordVideoLabel = t?.recordVideo ?? 'Record Video';
    final takePhotoLabel = t?.takePhoto ?? 'Take Photo';
    final chooseGalleryLabel = t?.pickFromGallery ?? 'Choose from Gallery';
    final removePhotoLabel = t?.removePhoto ?? 'Remove Photo';

    return show<ImageSource?>(
      context: context,
      title: title,
      scrollable: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(
              includeVideo ? CupertinoIcons.video_camera : CupertinoIcons.camera,
              color: theme.colorScheme.primary,
            ),
            title: Text(includeVideo ? recordVideoLabel : takePhotoLabel),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            onTap: () => Navigator.of(context).pop(ImageSource.camera),
          ),
          const SizedBox(height: AppSpacing.xs),
          ListTile(
            leading: Icon(
              CupertinoIcons.photo_on_rectangle,
              color: theme.colorScheme.primary,
            ),
            title: Text(chooseGalleryLabel),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            onTap: () => Navigator.of(context).pop(ImageSource.gallery),
          ),
          if (onRemove != null) ...[
            const SizedBox(height: AppSpacing.xs),
            ListTile(
              leading: Icon(
                CupertinoIcons.trash,
                color: theme.colorScheme.error,
              ),
              title: Text(
                removePhotoLabel,
                style: TextStyle(color: theme.colorScheme.error),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              onTap: () {
                Navigator.of(context).pop();
                onRemove();
              },
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
      sheetChild = Flexible(
        fit: FlexFit.loose,
        child: child,
      );
    }

    final hasHeader = (title != null && title!.isNotEmpty) ||
        titleWidget != null ||
        (actions != null && actions!.isNotEmpty);

    final defaultPadding = EdgeInsets.fromLTRB(
      AppSpacing.screenPadding,
      0,
      AppSpacing.screenPadding,
      bottomInset > 0 ? AppSpacing.md : AppSpacing.screenPadding + safeBottom,
    );

    final content = Padding(
      padding: contentPadding ?? defaultPadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasHeader) ...[
            Row(
              children: [
                if (titleWidget != null)
                  Expanded(child: titleWidget!)
                else if (title != null && title!.isNotEmpty)
                  Expanded(
                    child: Text(title!, style: theme.textTheme.headlineLarge),
                  )
                else
                  const Spacer(),
                ...?actions,
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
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

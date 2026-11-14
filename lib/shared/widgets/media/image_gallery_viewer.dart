import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import 'recipe_image.dart';

class ImageGalleryViewer extends StatefulWidget {
  const ImageGalleryViewer({
    super.key,
    required this.urls,
    this.initialIndex = 0,
  });

  final List<String> urls;
  final int initialIndex;

  static void show(
    BuildContext context,
    List<String> urls, {
    int initialIndex = 0,
  }) {
    Navigator.of(context).push(
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (context) =>
            ImageGalleryViewer(urls: urls, initialIndex: initialIndex),
      ),
    );
  }

  @override
  State<ImageGalleryViewer> createState() => _ImageGalleryViewerState();
}

class _ImageGalleryViewerState extends State<ImageGalleryViewer> {
  late final PageController _pageController;
  late int _currentIndex;
  bool _isZooming = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.urls.length,
            physics: _isZooming
                ? const NeverScrollableScrollPhysics()
                : const BouncingScrollPhysics(),
            onPageChanged: (index) => setState(() => _currentIndex = index),
            itemBuilder: (context, index) {
              return InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                onInteractionStart: (_) => setState(() => _isZooming = true),
                onInteractionEnd: (_) => setState(() => _isZooming = false),
                child: Center(
                  child: RecipeImage(
                    url: widget.urls[index],
                    fit: BoxFit.contain,
                    borderRadius: BorderRadius.zero,
                  ),
                ),
              );
            },
          ),
          // Top controls
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
                bottom: AppSpacing.md,
                left: AppSpacing.md,
                right: AppSpacing.md,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.overlayMid, AppColors.transparent],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const AppIcon(
                      AppIcons.close,
                      color: AppColors.textOnDark,
                      size: AppIconSize.feature,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  if (widget.urls.length > 1)
                    Text(
                      '${_currentIndex + 1} / ${widget.urls.length}',
                      style: AppTypography.headline.copyWith(
                        color: AppColors.textOnDark,
                      ),
                    ),
                  const SizedBox(width: AppSpacing.hitTarget),
                ],
              ),
            ),
          ),
          if (widget.urls.length > 1) ...[
            // Left Chevron
            if (_currentIndex > 0)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.md),
                  child: CircleAvatar(
                    backgroundColor: AppColors.overlayMid,
                    child: IconButton(
                      icon: const AppIcon(
                        AppIcons.back,
                        color: AppColors.textOnDark,
                        size: AppIconSize.control,
                      ),
                      onPressed: () {
                        _pageController.previousPage(
                          duration: AppAnimations.medium,
                          curve: AppAnimations.standard,
                        );
                      },
                    ),
                  ),
                ),
              ),
            // Right Chevron
            if (_currentIndex < widget.urls.length - 1)
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.md),
                  child: CircleAvatar(
                    backgroundColor: AppColors.overlayMid,
                    child: IconButton(
                      icon: const AppIcon(
                        AppIcons.forward,
                        color: AppColors.textOnDark,
                        size: AppIconSize.control,
                      ),
                      onPressed: () {
                        _pageController.nextPage(
                          duration: AppAnimations.medium,
                          curve: AppAnimations.standard,
                        );
                      },
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

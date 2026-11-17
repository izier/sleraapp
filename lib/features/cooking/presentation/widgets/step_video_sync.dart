import 'dart:io';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/media/image_gallery_viewer.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import 'step_youtube_embed.dart';

class StepVideoSync extends StatefulWidget {
  const StepVideoSync({
    super.key,
    required this.imageUrls,
    required this.videoUrls,
    this.videoTimestamp,
    this.videoEndTimestamp,
    this.fallbackVideoUrl,
    this.fallbackSourceUrl,
    this.requireStepClipForFallback = false,
    this.enforceClipEnd = true,
    this.autoActivateEmbed = false,
    this.compactPortrait = false,
    this.allowFullscreen = true,
    this.fullscreenMode = false,
    this.compactMode = false,
    this.fillFrame = false,
    this.onActivated,
    this.onFullscreenRequested,
    this.onExitFullscreen,
    this.onDismissCompact,
    this.height,
  });

  final List<String> imageUrls;
  final List<String> videoUrls;
  final int? videoTimestamp;
  final int? videoEndTimestamp;
  final String? fallbackVideoUrl;
  final String? fallbackSourceUrl;
  final bool requireStepClipForFallback;
  final bool enforceClipEnd;
  final bool autoActivateEmbed;
  final bool compactPortrait;
  final bool allowFullscreen;
  final bool fullscreenMode;
  final bool compactMode;
  final bool fillFrame;
  final VoidCallback? onActivated;
  final VoidCallback? onFullscreenRequested;
  final VoidCallback? onExitFullscreen;
  final VoidCallback? onDismissCompact;
  final double? height;

  /// Computes the inline slot height used by [StepVideoSync] so scroll
  /// placeholders match the player's rendered height.
  static double preferredInlineHeight(
    BuildContext context, {
    String? videoUrl,
    String? fallbackSourceUrl,
    bool compactPortrait = false,
    double? explicitHeight,
  }) {
    final screenSize = MediaQuery.sizeOf(context);
    final isPortrait =
        (videoUrl != null && isPortraitYouTubeUrl(videoUrl)) ||
        (fallbackSourceUrl != null && isPortraitYouTubeUrl(fallbackSourceUrl));
    if (isPortrait) {
      if (compactPortrait) {
        return (explicitHeight ?? 230.0).clamp(210.0, 260.0).toDouble();
      }
      return (screenSize.height * 0.46).clamp(320.0, 420.0).toDouble();
    }
    return explicitHeight ?? (screenSize.width < 380 ? 250.0 : 284.0);
  }

  /// Opens [StepVideoSync] inside a dedicated fullscreen theater dialog.
  static Future<void> showFullscreen(
    BuildContext context, {
    required List<String> imageUrls,
    required List<String> videoUrls,
    int? videoTimestamp,
    int? videoEndTimestamp,
    String? fallbackVideoUrl,
    String? fallbackSourceUrl,
    bool requireStepClipForFallback = false,
    bool enforceClipEnd = true,
  }) {
    return Navigator.of(context, rootNavigator: true).push(
      CupertinoPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => Scaffold(
          backgroundColor: AppColors.bgDark,
          body: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxl,
                      ),
                      child: StepVideoSync(
                        imageUrls: imageUrls,
                        videoUrls: videoUrls,
                        videoTimestamp: videoTimestamp,
                        videoEndTimestamp: videoEndTimestamp,
                        fallbackVideoUrl: fallbackVideoUrl,
                        fallbackSourceUrl: fallbackSourceUrl,
                        requireStepClipForFallback: requireStepClipForFallback,
                        enforceClipEnd: enforceClipEnd,
                        autoActivateEmbed: true,
                        allowFullscreen: false,
                        fullscreenMode: true,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: AppSpacing.md,
                  left: AppSpacing.md,
                  child: SleraIconButton.tonal(
                    appIcon: AppIcons.close,
                    color: AppColors.overlayMid,
                    iconColor: AppColors.textOnDark,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  State<StepVideoSync> createState() => StepVideoSyncState();
}

class StepVideoSyncState extends State<StepVideoSync> {
  int _currentPage = 0;
  int _ytReplayToken = 0;
  double? _resolvedVideoAspectRatio;
  late final PageController _mediaPageController;
  final _videoPlayerKey = GlobalKey<_StepVideoPlayerState>();
  final Map<int, GlobalKey> _embedSlideKeys = <int, GlobalKey>{};

  GlobalKey _embedKeyForSlide(int index) =>
      _embedSlideKeys.putIfAbsent(index, () => GlobalKey());

  bool _isPortraitVideoUrl(String videoUrl) {
    if (isPortraitYouTubeUrl(videoUrl)) return true;
    final fallbackVideo = widget.fallbackVideoUrl?.trim();
    if (fallbackVideo != null &&
        fallbackVideo.isNotEmpty &&
        isPortraitYouTubeUrl(fallbackVideo)) {
      return true;
    }
    final fallbackSource = widget.fallbackSourceUrl?.trim();
    if (fallbackSource != null &&
        fallbackSource.isNotEmpty &&
        isPortraitYouTubeUrl(fallbackSource)) {
      return true;
    }
    return _resolvedVideoAspectRatio != null &&
        _resolvedVideoAspectRatio! < 0.9;
  }

  bool get _hasExplicitStepClip =>
      (widget.videoTimestamp != null && widget.videoTimestamp! > 0) ||
      (widget.videoEndTimestamp != null &&
          widget.videoEndTimestamp! > (widget.videoTimestamp ?? 0));

  List<String> get _effectiveVideoUrls {
    if (widget.videoUrls.isNotEmpty) {
      return widget.videoUrls;
    }
    if (widget.requireStepClipForFallback && !_hasExplicitStepClip) {
      return const [];
    }
    final fallbackVideo = widget.fallbackVideoUrl?.trim();
    if (fallbackVideo != null && fallbackVideo.isNotEmpty) {
      return [fallbackVideo];
    }
    final fallbackSource = widget.fallbackSourceUrl?.trim();
    if (fallbackSource != null &&
        fallbackSource.isNotEmpty &&
        extractYouTubeVideoId(fallbackSource) != null) {
      return [fallbackSource];
    }
    return const [];
  }

  @override
  void initState() {
    super.initState();
    _mediaPageController = PageController(initialPage: _currentPage);
  }

  @override
  void dispose() {
    _mediaPageController.dispose();
    super.dispose();
  }

  void nextMedia() {
    if (_mediaPageController.hasClients) {
      final next = _currentPage + 1;
      final totalItems = widget.imageUrls.length + _effectiveVideoUrls.length;
      if (next < totalItems) {
        _mediaPageController.animateToPage(
          next,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    }
  }

  void previousMedia() {
    if (_mediaPageController.hasClients) {
      final prev = _currentPage - 1;
      if (prev >= 0) {
        _mediaPageController.animateToPage(
          prev,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    }
  }

  void playVideo() {
    widget.onActivated?.call();
    if (_videoPlayerKey.currentState != null) {
      _videoPlayerKey.currentState!.playVideo();
      return;
    }
    if (_effectiveVideoUrls.any((u) => extractYouTubeVideoId(u) != null)) {
      setState(() => _ytReplayToken++);
    }
  }

  /// Seeks the active video slide back to [widget.videoTimestamp] and plays.
  void restartFromTimestamp() {
    widget.onActivated?.call();
    if (_videoPlayerKey.currentState != null) {
      _videoPlayerKey.currentState!._replayClip();
      return;
    }
    if (_effectiveVideoUrls.any((u) => extractYouTubeVideoId(u) != null)) {
      setState(() => _ytReplayToken++);
    }
  }

  void pauseVideo() {
    _videoPlayerKey.currentState?.pauseVideo();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveVideos = _effectiveVideoUrls;
    final totalImages = widget.imageUrls.length;
    final totalVideos = effectiveVideos.length;
    final totalItems = totalImages + totalVideos;

    if (totalItems == 0) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final t = AppLocalizations.of(context);
    final screenSize = MediaQuery.sizeOf(context);
    final hasPortraitVideo = effectiveVideos.any(_isPortraitVideoUrl);
    final activeVideoIndex = _currentPage - totalImages;
    final activePageIsPortraitVideo =
        activeVideoIndex >= 0 &&
        activeVideoIndex < effectiveVideos.length &&
        _isPortraitVideoUrl(effectiveVideos[activeVideoIndex]);
    final isPortraitActive =
        activePageIsPortraitVideo || (totalImages == 0 && hasPortraitVideo);

    final double mediaHeight;
    if (widget.fullscreenMode) {
      final safeVertical = MediaQuery.paddingOf(context).vertical;
      final available = (screenSize.height - safeVertical - (AppSpacing.xxl * 2))
          .clamp(220.0, screenSize.height);
      mediaHeight =
          widget.height ??
          (isPortraitActive
              ? available
              : (screenSize.width * (9 / 16)).clamp(220.0, available));
    } else if (widget.height != null) {
      mediaHeight = widget.height!;
    } else {
      final landscapeHeight = screenSize.width < 380 ? 250.0 : 284.0;
      final portraitTheaterHeight = (screenSize.height * 0.46)
          .clamp(320.0, 420.0)
          .toDouble();
      const portraitCompactHeight = 230.0;
      mediaHeight = isPortraitActive
          ? (widget.compactPortrait
                ? portraitCompactHeight
                : portraitTheaterHeight)
          : landscapeHeight;
    }

    final slideHorizontalPadding =
        (widget.fullscreenMode || widget.compactMode || totalItems <= 1)
        ? EdgeInsets.zero
        : const EdgeInsets.symmetric(horizontal: AppSpacing.xs);

    final mediaBoxChild = PageView.builder(
      controller: _mediaPageController,
      physics: totalItems > 1 ? null : const NeverScrollableScrollPhysics(),
      itemCount: totalItems,
      onPageChanged: (index) {
        setState(() => _currentPage = index);
      },
      itemBuilder: (context, index) {
        if (index < totalImages) {
          return Padding(
            padding: slideHorizontalPadding,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RecipeImage(
                  url: widget.imageUrls[index],
                  width: double.infinity,
                  height: mediaHeight,
                  fit: widget.fullscreenMode ? BoxFit.contain : BoxFit.cover,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  enableFullscreen: widget.allowFullscreen,
                  galleryUrls: widget.imageUrls,
                ),
                if (widget.allowFullscreen)
                  Positioned(
                    top: AppSpacing.sm,
                    right: AppSpacing.sm,
                    child: SleraIconButton.tonal(
                      size: SleraIconButtonSize.small,
                      icon: Icons.fullscreen_rounded,
                      color: AppColors.overlayMid,
                      iconColor: AppColors.textOnDark,
                      onPressed: () => ImageGalleryViewer.show(
                        context,
                        widget.imageUrls,
                        initialIndex: index,
                      ),
                    ),
                  ),
              ],
            ),
          );
        } else {
          // Render video or YouTube step clip
          final videoUrl = effectiveVideos[index - totalImages];
          final youtubeVideoId = extractYouTubeVideoId(videoUrl);
          final isPortrait = _isPortraitVideoUrl(videoUrl);
          final player = youtubeVideoId != null
              ? StepYouTubeEmbed(
                  videoId: youtubeVideoId,
                  startSeconds: widget.videoTimestamp,
                  endSeconds: widget.videoEndTimestamp,
                  replayToken: _ytReplayToken,
                  enforceClipEnd: widget.enforceClipEnd,
                  autoActivate: widget.autoActivateEmbed,
                  fullscreenMode: widget.fullscreenMode,
                  allowHorizontalDragGestures: totalItems <= 1,
                  onActivated: widget.onActivated,
                )
              : _StepVideoPlayer(
                  key: index == _currentPage ? _videoPlayerKey : null,
                  url: videoUrl,
                  videoTimestamp: widget.videoTimestamp,
                  videoEndTimestamp: widget.videoEndTimestamp,
                  enforceClipEnd: widget.enforceClipEnd,
                  onActivated: widget.onActivated,
                  onAspectRatioResolved: (ratio) {
                    if (!mounted || ratio <= 0) return;
                    if (_resolvedVideoAspectRatio == ratio) return;
                    setState(() => _resolvedVideoAspectRatio = ratio);
                  },
                );

          final controlSize = widget.fullscreenMode
              ? SleraIconButtonSize.medium
              : SleraIconButtonSize.small;
          final controlGap = widget.fullscreenMode
              ? AppSpacing.md
              : (widget.compactMode ? AppSpacing.xs : AppSpacing.sm);

          Widget buildControlButton({
            IconData? icon,
            AppIconPair? appIcon,
            String? tooltip,
            VoidCallback? onPressed,
          }) {
            final useDarkScrim = widget.fullscreenMode || widget.fillFrame;
            return SleraIconButton.tonal(
              size: controlSize,
              icon: icon,
              appIcon: appIcon,
              color: useDarkScrim
                  ? AppColors.overlayMid
                  : theme.colorScheme.surfaceContainerHighest,
              iconColor: useDarkScrim
                  ? AppColors.textOnDark
                  : theme.colorScheme.onSurface,
              tooltip: tooltip,
              onPressed: onPressed,
            );
          }

          final rawControlButtons = <Widget>[
            buildControlButton(
              icon: Icons.replay_rounded,
              tooltip: (widget.videoTimestamp ?? 0) > 0
                  ? '${t?.reset ?? 'Restart'} ${formatClipTimestampRange(widget.videoTimestamp, null)}'
                  : (t?.reset ?? 'Restart'),
              onPressed: restartFromTimestamp,
            ),
            if (widget.fullscreenMode && widget.onExitFullscreen != null)
              buildControlButton(
                icon: Icons.fullscreen_exit_rounded,
                onPressed: widget.onExitFullscreen,
              )
            else if (widget.allowFullscreen)
              buildControlButton(
                icon: Icons.fullscreen_rounded,
                onPressed:
                    widget.onFullscreenRequested ??
                    () => StepVideoSync.showFullscreen(
                      context,
                      imageUrls: const [],
                      videoUrls: [videoUrl],
                      videoTimestamp: widget.videoTimestamp,
                      videoEndTimestamp: widget.videoEndTimestamp,
                      fallbackVideoUrl: widget.fallbackVideoUrl,
                      fallbackSourceUrl: widget.fallbackSourceUrl,
                      requireStepClipForFallback:
                          widget.requireStepClipForFallback,
                      enforceClipEnd: widget.enforceClipEnd,
                    ),
              ),
            if (widget.compactMode && widget.onDismissCompact != null)
              buildControlButton(
                appIcon: AppIcons.close,
                onPressed: widget.onDismissCompact,
              ),
          ];

          Widget buildControlsLayout({
            required Axis axis,
            MainAxisAlignment mainAxisAlignment = MainAxisAlignment.end,
            MainAxisSize mainAxisSize = MainAxisSize.max,
          }) {
            final spaced = <Widget>[
              for (int i = 0; i < rawControlButtons.length; i++) ...[
                if (i > 0)
                  axis == Axis.horizontal
                      ? SizedBox(width: controlGap)
                      : SizedBox(height: controlGap),
                rawControlButtons[i],
              ],
            ];
            if (axis == Axis.vertical) {
              return Column(mainAxisSize: MainAxisSize.min, children: spaced);
            }
            return Row(
              mainAxisSize: mainAxisSize,
              mainAxisAlignment: mainAxisAlignment,
              children: spaced,
            );
          }

          final portraitRatio = (_resolvedVideoAspectRatio ?? (9 / 16))
              .clamp(9 / 16, 4 / 5)
              .toDouble();

          return Padding(
            padding: slideHorizontalPadding,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final buttonCount = rawControlButtons.length;
                final neededHorizontalSideWidth =
                    (buttonCount * 32.0) +
                    ((buttonCount - 1).clamp(0, 3) * AppSpacing.sm) +
                    AppSpacing.md +
                    AppSpacing.xs;
                const neededVerticalSideWidth =
                    32.0 + AppSpacing.md + AppSpacing.xs;
                final maxPortraitVideoWidth =
                    constraints.maxHeight * portraitRatio;
                final sidePillarWidth =
                    (constraints.maxWidth - maxPortraitVideoWidth) / 2;
                final canPlaceSideHorizontal =
                    isPortrait &&
                    !widget.compactMode &&
                    !widget.fullscreenMode &&
                    sidePillarWidth >= neededHorizontalSideWidth;
                final canPlaceSideVertical =
                    isPortrait &&
                    !widget.compactMode &&
                    !widget.fullscreenMode &&
                    !canPlaceSideHorizontal &&
                    sidePillarWidth >= neededVerticalSideWidth;
                final canPlaceInSidePillar =
                    canPlaceSideHorizontal || canPlaceSideVertical;
                final showTopControls =
                    rawControlButtons.isNotEmpty && widget.compactMode;
                final showBottomControls =
                    rawControlButtons.isNotEmpty &&
                    (widget.fullscreenMode ||
                        (!widget.compactMode && !canPlaceInSidePillar));

                final useDarkCanvas = widget.fullscreenMode || widget.fillFrame;
                final innerCardRadius = (widget.fullscreenMode || widget.fillFrame)
                    ? 0.0
                    : AppRadius.xl;

                return Container(
                  decoration: useDarkCanvas
                      ? const BoxDecoration(color: AppColors.bgDark)
                      : null,
                  clipBehavior: useDarkCanvas ? Clip.antiAlias : Clip.none,
                  child: Column(
                    children: [
                      if (showTopControls)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: buildControlsLayout(
                            axis: Axis.horizontal,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          ),
                        ),
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Center(
                              child: Container(
                                decoration: widget.compactMode
                                    ? BoxDecoration(
                                        color: AppColors.bgDark,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.xl,
                                        ),
                                        boxShadow: AppShadows.modal,
                                      )
                                    : (useDarkCanvas
                                          ? null
                                          : BoxDecoration(
                                              color: AppColors.bgDark,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    innerCardRadius,
                                                  ),
                                            )),
                                clipBehavior:
                                    innerCardRadius > 0 ? Clip.antiAlias : Clip.none,
                                child: AspectRatio(
                                  aspectRatio: isPortrait
                                      ? portraitRatio
                                      : (16 / 9),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.zero,
                                    child: KeyedSubtree(
                                      key: _embedKeyForSlide(index),
                                      child: player,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (canPlaceInSidePillar)
                              Positioned(
                                bottom: AppSpacing.md,
                                right: AppSpacing.md,
                                child: buildControlsLayout(
                                  axis: canPlaceSideHorizontal
                                      ? Axis.horizontal
                                      : Axis.vertical,
                                  mainAxisSize: MainAxisSize.min,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (showBottomControls)
                        SafeArea(
                          top: false,
                          bottom: widget.fullscreenMode,
                          left: false,
                          right: false,
                          child: Padding(
                            padding: widget.fullscreenMode
                                ? const EdgeInsets.all(AppSpacing.md)
                                : const EdgeInsets.fromLTRB(
                                    AppSpacing.md,
                                    AppSpacing.xs,
                                    AppSpacing.md,
                                    0.0,
                                  ),
                            child: buildControlsLayout(
                              axis: Axis.horizontal,
                              mainAxisAlignment: MainAxisAlignment.end,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          );
        }
      },
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRect(
          child: SizedBox(height: mediaHeight, child: mediaBoxChild),
        ),
        if (totalItems > 1) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SleraIconButton.ghost(
                size: SleraIconButtonSize.small,
                appIcon: AppIcons.back,
                onPressed: _currentPage > 0
                    ? () {
                        _mediaPageController.previousPage(
                          duration: AppAnimations.medium,
                          curve: AppAnimations.standard,
                        );
                      }
                    : null,
              ),
              const SizedBox(width: AppSpacing.xs),
              ...List.generate(totalItems, (index) {
                return GestureDetector(
                  onTap: () {
                    _mediaPageController.animateToPage(
                      index,
                      duration: AppAnimations.medium,
                      curve: AppAnimations.standard,
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                    width: _currentPage == index ? 10 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _currentPage == index
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant.withValues(
                              alpha: 0.4,
                            ),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                );
              }),
              const SizedBox(width: AppSpacing.xs),
              SleraIconButton.ghost(
                size: SleraIconButtonSize.small,
                appIcon: AppIcons.forward,
                onPressed: _currentPage < totalItems - 1
                    ? () {
                        _mediaPageController.nextPage(
                          duration: AppAnimations.medium,
                          curve: AppAnimations.standard,
                        );
                      }
                    : null,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _StepVideoPlayer extends StatefulWidget {
  const _StepVideoPlayer({
    super.key,
    required this.url,
    this.videoTimestamp,
    this.videoEndTimestamp,
    this.enforceClipEnd = true,
    this.onActivated,
    this.onAspectRatioResolved,
  });

  final String url;
  final int? videoTimestamp;
  final int? videoEndTimestamp;
  final bool enforceClipEnd;
  final VoidCallback? onActivated;
  final ValueChanged<double>? onAspectRatioResolved;

  @override
  State<_StepVideoPlayer> createState() => _StepVideoPlayerState();
}

class _StepVideoPlayerState extends State<_StepVideoPlayer> {
  VideoPlayerController? _controller;
  bool _hasError = false;
  bool _showControls = true;
  bool _clipEnded = false;

  void playVideo() {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (!_controller!.value.isPlaying) {
      _togglePlay();
    }
  }

  void pauseVideo() {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (_controller!.value.isPlaying) {
      _togglePlay();
    }
  }

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  @override
  void didUpdateWidget(covariant _StepVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _controller?.removeListener(_onVideoProgress);
      _controller?.dispose();
      _controller = null;
      _hasError = false;
      _clipEnded = false;
      _initializePlayer();
      return;
    }

    if (oldWidget.videoTimestamp != widget.videoTimestamp &&
        _controller != null &&
        _controller!.value.isInitialized) {
      _clipEnded = false;
      final seekTarget = widget.videoTimestamp ?? 0;
      _controller!.seekTo(Duration(seconds: seekTarget));
    }
  }

  Future<void> _initializePlayer() async {
    final uri = Uri.tryParse(widget.url);
    final isNetwork =
        widget.url.startsWith('http://') || widget.url.startsWith('https://');

    try {
      if (isNetwork && uri != null) {
        _controller = VideoPlayerController.networkUrl(uri);
      } else if (!kIsWeb) {
        _controller = VideoPlayerController.file(File(widget.url));
      } else {
        throw UnsupportedError('Unsupported video source on web');
      }
      await _controller!.initialize();
      _controller!.addListener(_onVideoProgress);
      final ratio = _controller!.value.aspectRatio;
      if (ratio > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onAspectRatioResolved?.call(ratio);
        });
      }
      if (widget.videoTimestamp != null && widget.videoTimestamp! > 0) {
        await _controller!.seekTo(
          Duration(seconds: widget.videoTimestamp!),
        );
      }
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        setState(() => _hasError = true);
      }
    }
  }

  void _onVideoProgress() {
    if (!widget.enforceClipEnd) return;
    final controller = _controller;
    final endSec = widget.videoEndTimestamp;
    if (controller == null ||
        endSec == null ||
        endSec <= (widget.videoTimestamp ?? 0)) {
      return;
    }
    if (!controller.value.isInitialized || !controller.value.isPlaying) return;
    if (controller.value.position >= Duration(seconds: endSec)) {
      controller.pause();
      if (mounted) {
        setState(() {
          _clipEnded = true;
          _showControls = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onVideoProgress);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      await controller.pause();
      if (mounted) setState(() => _showControls = true);
      return;
    }

    if (widget.enforceClipEnd) {
      final startSec = widget.videoTimestamp ?? 0;
      final endSec = widget.videoEndTimestamp;
      final position = controller.value.position;
      final shouldRewindToClipStart =
          _clipEnded ||
          (startSec > 0 && position < Duration(seconds: startSec)) ||
          (endSec != null &&
              endSec > startSec &&
              position >= Duration(seconds: endSec));
      if (shouldRewindToClipStart) {
        await controller.seekTo(Duration(seconds: startSec));
      }
    }

    _clipEnded = false;
    await controller.play();
    widget.onActivated?.call();
    if (mounted) setState(() {});
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted && _controller?.value.isPlaying == true) {
        setState(() => _showControls = false);
      }
    });
  }

  Future<void> _replayClip() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final startSec = widget.videoTimestamp ?? 0;
    _clipEnded = false;
    await controller.seekTo(Duration(seconds: startSec));
    await controller.play();
    widget.onActivated?.call();
    if (mounted) setState(() => _showControls = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context);
    final controller = _controller;

    if (_hasError) {
      return Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: theme.colorScheme.error),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(
              AppIcons.warning,
              selected: true,
              color: theme.colorScheme.onErrorContainer,
              size: AppIconSize.feature,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              t?.errorPlayingVideo ?? 'Error playing video',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ],
        ),
      );
    }

    if (controller == null || !controller.value.isInitialized) {
      return Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        alignment: Alignment.center,
        child: const CircularProgressIndicator.adaptive(),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgDark,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: VideoPlayer(controller),
            ),
          ),
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                setState(() => _showControls = !_showControls);
              },
            ),
          ),
          AnimatedOpacity(
            opacity: _showControls ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: IgnorePointer(
              ignoring: !_showControls,
              child: Container(
                color: AppColors.overlayLight,
                alignment: Alignment.center,
                child: SleraIconButton.filled(
                  size: SleraIconButtonSize.large,
                  appIcon: controller.value.isPlaying
                      ? AppIcons.pause
                      : AppIcons.play,
                  selected: true,
                  color: AppColors.overlayMid,
                  iconColor: AppColors.textOnDark,
                  onPressed: _togglePlay,
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: VideoProgressIndicator(
              controller,
              allowScrubbing: true,
              colors: VideoProgressColors(
                playedColor: theme.colorScheme.primary,
                bufferedColor: AppColors.dividerDark,
                backgroundColor: AppColors.dividerDark.withValues(alpha: 0.5),
              ),
            ),
          ),
          // Step Video Timestamp Clip Badge
          if ((widget.videoTimestamp != null && widget.videoTimestamp! > 0) ||
              (widget.enforceClipEnd &&
                  widget.videoEndTimestamp != null &&
                  widget.videoEndTimestamp! > (widget.videoTimestamp ?? 0)))
            Positioned(
              top: AppSpacing.sm,
              left: AppSpacing.sm,
              child: AnimatedOpacity(
                opacity: _showControls ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: IgnorePointer(
                  ignoring: !_showControls,
                  child: GestureDetector(
                    onTap: _replayClip,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.overlayMid,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.dividerDark, width: 0.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppIcon(
                            AppIcons.timer,
                            color: AppColors.warning,
                            size: 12,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            formatClipTimestampRange(
                              widget.videoTimestamp,
                              widget.enforceClipEnd
                                  ? widget.videoEndTimestamp
                                  : null,
                            ),
                            style: AppTypography.caption2.copyWith(
                              color: AppColors.textOnDark,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: AppSpacing.md,
            right: AppSpacing.sm,
            child: AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: !_showControls,
                child: SleraIconButton.tonal(
                  size: SleraIconButtonSize.small,
                  appIcon: controller.value.volume > 0
                      ? AppIcons.volumeOn
                      : AppIcons.volumeOff,
                  color: AppColors.overlayMid,
                  iconColor: AppColors.textOnDark,
                  onPressed: () {
                    setState(() {
                      controller.setVolume(
                        controller.value.volume > 0 ? 0.0 : 1.0,
                      );
                    });
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


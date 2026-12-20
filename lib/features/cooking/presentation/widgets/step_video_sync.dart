import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import 'step_social_video_embed.dart';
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
    this.fullscreenMode = false,
    this.compactMode = false,
    this.fillFrame = false,
    this.fillAvailableWidth = false,
    this.borderRadius,
    this.showTimestampBadge = true,
    this.onActivated,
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
  final bool fullscreenMode;
  final bool compactMode;
  final bool fillFrame;
  final bool fillAvailableWidth;
  final BorderRadius? borderRadius;
  final bool showTimestampBadge;
  final VoidCallback? onActivated;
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
    final maxHeight = math.max(140.0, screenSize.height * 0.62);
    final isPortrait =
        (videoUrl != null && isPortraitSocialVideoUrl(videoUrl)) ||
        (fallbackSourceUrl != null &&
            isPortraitSocialVideoUrl(fallbackSourceUrl));
    if (isPortrait) {
      if (compactPortrait) {
        final maxCompact = math.min(400.0, maxHeight);
        final minCompact = math.min(320.0, maxCompact);
        return (explicitHeight ?? (screenSize.height * 0.44))
            .clamp(minCompact, maxCompact)
            .toDouble();
      }
      final maxPortrait = math.min(520.0, maxHeight);
      final minPortrait = math.min(380.0, maxPortrait);
      return (screenSize.height * 0.56)
          .clamp(minPortrait, maxPortrait)
          .toDouble();
    }
    if (explicitHeight != null) {
      return explicitHeight.clamp(120.0, maxHeight).toDouble();
    }
    final maxLandscape = math.min(320.0, maxHeight);
    final minLandscape = math.min(210.0, maxLandscape);
    return (screenSize.width * (9 / 16))
        .clamp(minLandscape, maxLandscape)
        .toDouble();
  }

  @override
  State<StepVideoSync> createState() => StepVideoSyncState();
}

class StepVideoSyncState extends State<StepVideoSync> {
  int _currentPage = 0;
  int _ytReplayToken = 0;
  int _ytPauseToken = 0;
  double? _resolvedVideoAspectRatio;
  late final PageController _mediaPageController;
  final _videoPlayerKey = GlobalKey<_StepVideoPlayerState>();
  final Map<int, GlobalKey> _embedSlideKeys = <int, GlobalKey>{};

  GlobalKey _embedKeyForSlide(int index) =>
      _embedSlideKeys.putIfAbsent(index, () => GlobalKey());

  bool _isPortraitVideoUrl(String videoUrl) {
    if (isPortraitSocialVideoUrl(videoUrl)) return true;
    final fallbackVideo = widget.fallbackVideoUrl?.trim();
    if (fallbackVideo != null &&
        fallbackVideo.isNotEmpty &&
        isPortraitSocialVideoUrl(fallbackVideo)) {
      return true;
    }
    final fallbackSource = widget.fallbackSourceUrl?.trim();
    if (fallbackSource != null &&
        fallbackSource.isNotEmpty &&
        isPortraitSocialVideoUrl(fallbackSource)) {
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
        (extractYouTubeVideoId(fallbackSource) != null ||
            extractSocialVideoRef(fallbackSource) != null)) {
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
          duration: AppAnimations.medium,
          curve: AppAnimations.standard,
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
          duration: AppAnimations.medium,
          curve: AppAnimations.standard,
        );
      }
    }
  }

  bool _hasControllableEmbed() => _effectiveVideoUrls.any(
    (u) =>
        extractYouTubeVideoId(u) != null ||
        (extractSocialVideoRef(u)?.supportsJsTimestampSeek ?? false),
  );

  void playVideo() {
    widget.onActivated?.call();
    if (_videoPlayerKey.currentState != null) {
      _videoPlayerKey.currentState!.playVideo();
      return;
    }
    if (_hasControllableEmbed()) {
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
    if (_hasControllableEmbed()) {
      setState(() => _ytReplayToken++);
    }
  }

  void pauseVideo() {
    _videoPlayerKey.currentState?.pauseVideo();
    if (_hasControllableEmbed()) {
      setState(() => _ytPauseToken++);
    }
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
      final available = math.max(
        220.0,
        screenSize.height - safeVertical - (AppSpacing.xxl * 2),
      );
      mediaHeight =
          widget.height ??
          (isPortraitActive
              ? available
              : (screenSize.width * (9 / 16)).clamp(220.0, available));
    } else if (widget.height != null) {
      mediaHeight = widget.height!;
    } else {
      final landscapeHeight = (screenSize.width * (9 / 16))
          .clamp(210.0, 320.0)
          .toDouble();
      final portraitTheaterHeight = (screenSize.height * 0.56)
          .clamp(380.0, 520.0)
          .toDouble();
      final portraitCompactHeight = (screenSize.height * 0.44)
          .clamp(320.0, 400.0)
          .toDouble();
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
            child: RecipeImage(
              url: widget.imageUrls[index],
              width: double.infinity,
              height: mediaHeight,
              fit: widget.fullscreenMode ? BoxFit.contain : BoxFit.cover,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              enableFullscreen: true,
              galleryUrls: widget.imageUrls,
            ),
          );
        } else {
          // Render video, YouTube, or official TikTok/Instagram step embed
          final videoUrl = effectiveVideos[index - totalImages];
          final youtubeVideoId = extractYouTubeVideoId(videoUrl);
          final isYouTube = youtubeVideoId != null;
          final socialVideoRef = isYouTube
              ? null
              : extractSocialVideoRef(videoUrl);
          final isPortrait = _isPortraitVideoUrl(videoUrl);
          final effectiveBorderRadius =
              widget.borderRadius ??
              (widget.fullscreenMode
                  ? BorderRadius.zero
                  : BorderRadius.circular(AppRadius.xl));
          final player = isYouTube
              ? StepYouTubeEmbed(
                  videoId: youtubeVideoId,
                  startSeconds: widget.videoTimestamp,
                  endSeconds: widget.videoEndTimestamp,
                  replayToken: _ytReplayToken,
                  pauseToken: _ytPauseToken,
                  enforceClipEnd: widget.enforceClipEnd,
                  autoActivate: widget.autoActivateEmbed,
                  fullscreenMode: widget.fullscreenMode,
                  allowHorizontalDragGestures: totalItems <= 1,
                  showTimestampBadge: widget.showTimestampBadge,
                  borderRadius: effectiveBorderRadius,
                  onActivated: widget.onActivated,
                )
              : socialVideoRef != null
              ? StepSocialVideoEmbed(
                  videoRef: socialVideoRef,
                  startSeconds: widget.videoTimestamp,
                  endSeconds: widget.videoEndTimestamp,
                  replayToken: _ytReplayToken,
                  pauseToken: _ytPauseToken,
                  enforceClipEnd: widget.enforceClipEnd,
                  autoActivate: widget.autoActivateEmbed,
                  fullscreenMode: widget.fullscreenMode,
                  allowHorizontalDragGestures: totalItems <= 1,
                  showTimestampBadge: widget.showTimestampBadge,
                  borderRadius: effectiveBorderRadius,
                  onActivated: widget.onActivated,
                )
              : _StepVideoPlayer(
                  key: index == _currentPage ? _videoPlayerKey : null,
                  url: videoUrl,
                  videoTimestamp: widget.videoTimestamp,
                  videoEndTimestamp: widget.videoEndTimestamp,
                  enforceClipEnd: widget.enforceClipEnd,
                  compactMode: widget.compactMode,
                  borderRadius: effectiveBorderRadius,
                  onActivated: widget.onActivated,
                  onAspectRatioResolved: (ratio) {
                    if (!mounted || ratio <= 0) return;
                    if (_resolvedVideoAspectRatio == ratio) return;
                    setState(() => _resolvedVideoAspectRatio = ratio);
                  },
                );

          final portraitRatio = (_resolvedVideoAspectRatio ?? (9 / 16))
              .clamp(9 / 16, 4 / 5)
              .toDouble();

          return Padding(
            padding: slideHorizontalPadding,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final useDarkCanvas = widget.fullscreenMode;

                // When fillAvailableWidth is requested (e.g. singular Hero or
                // enlarged Cooking player), stretch across the full slot width
                // cleanly with exact corner geometry; otherwise keep natural
                // aspect ratio (9:16 portrait, 16:9 landscape).
                double? boxWidth;
                double? boxHeight;
                if (widget.fillAvailableWidth) {
                  boxWidth = constraints.hasBoundedWidth
                      ? constraints.maxWidth
                      : null;
                  boxHeight = constraints.hasBoundedHeight
                      ? constraints.maxHeight
                      : null;
                } else {
                  final targetRatio = isPortrait ? portraitRatio : (16 / 9);
                  if (constraints.hasBoundedWidth &&
                      constraints.hasBoundedHeight) {
                    var w = constraints.maxWidth;
                    var h = w / targetRatio;
                    if (h > constraints.maxHeight) {
                      h = constraints.maxHeight;
                      w = h * targetRatio;
                    }
                    boxWidth = w;
                    boxHeight = h;
                  } else if (constraints.hasBoundedWidth) {
                    boxWidth = constraints.maxWidth;
                    boxHeight = boxWidth / targetRatio;
                  } else if (constraints.hasBoundedHeight) {
                    boxHeight = constraints.maxHeight;
                    boxWidth = boxHeight * targetRatio;
                  }
                }

                // Keep a strictly invariant element path (SizedBox + DecoratedBox + ClipRRect)
                // across fillAvailableWidth, compactMode, borderRadius, and fullscreen changes
                // so Web HtmlElementView iframes and native platform views never reload or reset.
                final playerBox = SizedBox(
                  width: boxWidth,
                  height: boxHeight,
                  child: player,
                );

                return DecoratedBox(
                  decoration: useDarkCanvas
                      ? const BoxDecoration(color: AppColors.bgDark)
                      : const BoxDecoration(),
                  child: ClipRRect(
                    clipBehavior: useDarkCanvas ? Clip.antiAlias : Clip.none,
                    borderRadius: BorderRadius.zero,
                    child: Center(
                      child: DecoratedBox(
                        decoration: widget.compactMode
                            ? BoxDecoration(
                                borderRadius: effectiveBorderRadius,
                                boxShadow: AppShadows.modal,
                              )
                            : (effectiveBorderRadius != BorderRadius.zero
                                  ? BoxDecoration(
                                      borderRadius: effectiveBorderRadius,
                                    )
                                  : const BoxDecoration()),
                        child: ClipRRect(
                          clipBehavior: effectiveBorderRadius != BorderRadius.zero
                              ? Clip.antiAlias
                              : Clip.none,
                          borderRadius: effectiveBorderRadius,
                          child: KeyedSubtree(
                            key: _embedKeyForSlide(index),
                            child: playerBox,
                          ),
                        ),
                      ),
                    ),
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
    this.compactMode = false,
    this.borderRadius,
    this.onActivated,
    this.onAspectRatioResolved,
  });

  final String url;
  final int? videoTimestamp;
  final int? videoEndTimestamp;
  final bool enforceClipEnd;
  final bool compactMode;
  final BorderRadius? borderRadius;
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
  bool _isLooping = false;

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
      await _controller!.setLooping(_isLooping);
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
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (!widget.enforceClipEnd) {
      if (!_isLooping &&
          !controller.value.isPlaying &&
          controller.value.duration > Duration.zero &&
          controller.value.position >= controller.value.duration &&
          !_showControls) {
        if (mounted) setState(() => _showControls = true);
      }
      return;
    }
    final endSec = widget.videoEndTimestamp;
    if (endSec == null || endSec <= (widget.videoTimestamp ?? 0)) {
      return;
    }
    if (!controller.value.isPlaying) return;
    if (controller.value.position >= Duration(seconds: endSec)) {
      if (_isLooping) {
        controller.seekTo(Duration(seconds: widget.videoTimestamp ?? 0));
      } else {
        controller.pause();
        if (mounted) {
          setState(() {
            _clipEnded = true;
            _showControls = true;
          });
        }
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
    } else if (controller.value.duration > Duration.zero &&
        controller.value.position >= controller.value.duration) {
      await controller.seekTo(Duration.zero);
    }

    _clipEnded = false;
    await controller.play();
    widget.onActivated?.call();
    if (mounted) setState(() {});
    Future.delayed(const Duration(seconds: 2), () {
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
    if (mounted) setState(() => _showControls = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && _controller?.value.isPlaying == true) {
        setState(() => _showControls = false);
      }
    });
  }

  Future<void> _seekBy(Duration delta) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final duration = controller.value.duration;
    final nextPos = controller.value.position + delta;
    final clampedMs = nextPos.inMilliseconds.clamp(
      0,
      duration.inMilliseconds > 0 ? duration.inMilliseconds : 0,
    );
    await controller.seekTo(Duration(milliseconds: clampedMs));
  }

  Future<void> _toggleLooping() async {
    final next = !_isLooping;
    setState(() => _isLooping = next);
    await _controller?.setLooping(next);
  }

  String _formatDuration(Duration d) {
    final safe = d.isNegative ? Duration.zero : d;
    final minutes = safe.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = safe.inHours;
    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context);
    final controller = _controller;

    if (_hasError) {
      return Container(
        decoration: BoxDecoration(
          color: ext.errorBg,
          borderRadius: AppRadius.xlRadius,
          border: Border.all(color: ext.errorText.withValues(alpha: 0.4)),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(
              AppIcons.warning,
              selected: true,
              color: ext.errorText,
              size: AppIconSize.feature,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              t?.errorPlayingVideo ?? 'Error playing video',
              style: AppTypography.subheadline.copyWith(color: ext.errorText),
            ),
          ],
        ),
      );
    }

    if (controller == null || !controller.value.isInitialized) {
      return Container(
        decoration: BoxDecoration(
          color: ext.surfaceAltColor,
          borderRadius: AppRadius.xlRadius,
          border: Border.all(color: ext.borderHairline),
        ),
        alignment: Alignment.center,
        child: const AppleLoadingIndicator(),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final showSeekSkip = !widget.compactMode && constraints.maxWidth >= 250;
        final showTimeText = !widget.compactMode && constraints.maxWidth >= 210;

        return Container(
          decoration: BoxDecoration(
            color: AppColors.bgDark,
            borderRadius: widget.borderRadius ?? AppRadius.xlRadius,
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
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    setState(() => _showControls = !_showControls);
                  },
                ),
              ),
              AnimatedOpacity(
                opacity: _showControls ? 1.0 : 0.0,
                duration: AppAnimations.fast,
                child: IgnorePointer(
                  ignoring: !_showControls,
                  child: Center(
                    child: SleraIconButton.filled(
                      size: widget.compactMode
                          ? SleraIconButtonSize.medium
                          : SleraIconButtonSize.large,
                      appIcon: controller.value.isPlaying
                          ? AppIcons.pause
                          : AppIcons.play,
                      selected: true,
                      color: AppColors.overlayMid,
                      iconColor: AppColors.textOnDark,
                      tooltip: controller.value.isPlaying
                          ? t?.videoPauseTooltip
                          : t?.videoPlayTooltip,
                      onPressed: _togglePlay,
                    ),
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
                    duration: AppAnimations.fast,
                    child: IgnorePointer(
                      ignoring: !_showControls,
                      child: GestureDetector(
                        onTap: _replayClip,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.overlayMid,
                            borderRadius: AppRadius.mdRadius,
                            border: Border.all(
                              color: AppColors.overlaySubtleWhite,
                              width: 0.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AppIcon(
                                AppIcons.timer,
                                color: AppColors.warningTextDark,
                                size: AppIconSize.micro,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                formatClipTimestampRange(
                                  widget.videoTimestamp,
                                  widget.enforceClipEnd
                                      ? widget.videoEndTimestamp
                                      : null,
                                ),
                                style: AppTypography.caption2Emphasized
                                    .tabularFigures()
                                    .copyWith(color: AppColors.textOnDark),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: AnimatedOpacity(
                  opacity: _showControls ? 1.0 : 0.0,
                  duration: AppAnimations.fast,
                  child: IgnorePointer(
                    ignoring: !_showControls,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.xs,
                      ),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.transparent,
                            AppColors.overlayDark,
                          ],
                        ),
                      ),
                      child: ValueListenableBuilder<VideoPlayerValue>(
                        valueListenable: controller,
                        builder: (context, value, _) {
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              VideoProgressIndicator(
                                controller,
                                allowScrubbing: true,
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.xs,
                                ),
                                colors: VideoProgressColors(
                                  playedColor: AppColors.primary,
                                  bufferedColor: AppColors.dividerDark,
                                  backgroundColor: AppColors.dividerDark
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                              Row(
                                children: [
                                  SleraIconButton.ghost(
                                    size: SleraIconButtonSize.small,
                                    appIcon: value.isPlaying
                                        ? AppIcons.pause
                                        : AppIcons.play,
                                    selected: true,
                                    iconColor: AppColors.textOnDark,
                                    tooltip: value.isPlaying
                                        ? t?.videoPauseTooltip
                                        : t?.videoPlayTooltip,
                                    onPressed: _togglePlay,
                                  ),
                                  if (showSeekSkip)
                                    SleraIconButton.ghost(
                                      size: SleraIconButtonSize.small,
                                      appIcon: const AppIconPair.svg(
                                        svgOutline: SleraIcons.backward_step,
                                        svgFill: SleraIcons.backward_stepFill,
                                      ),
                                      iconColor: AppColors.textOnDark,
                                      tooltip: t?.videoSeekBackTooltip,
                                      onPressed: () =>
                                          _seekBy(const Duration(seconds: -5)),
                                    ),
                                  if (showSeekSkip)
                                    SleraIconButton.ghost(
                                      size: SleraIconButtonSize.small,
                                      appIcon: const AppIconPair.svg(
                                        svgOutline: SleraIcons.forward_step,
                                        svgFill: SleraIcons.forward_stepFill,
                                      ),
                                      iconColor: AppColors.textOnDark,
                                      tooltip: t?.videoSeekForwardTooltip,
                                      onPressed: () =>
                                          _seekBy(const Duration(seconds: 5)),
                                    ),
                                  SleraIconButton.ghost(
                                    size: SleraIconButtonSize.small,
                                    appIcon: AppIcons.undo,
                                    iconColor: AppColors.textOnDark,
                                    tooltip: t?.videoReplayTooltip,
                                    onPressed: _replayClip,
                                  ),
                                  SleraIconButton.ghost(
                                    size: SleraIconButtonSize.small,
                                    appIcon: AppIcons.refresh,
                                    selected: _isLooping,
                                    iconColor: _isLooping
                                        ? AppColors.primaryTextDark
                                        : AppColors.textOnDark,
                                    tooltip: _isLooping
                                        ? t?.videoLoopOnTooltip
                                        : t?.videoLoopOffTooltip,
                                    onPressed: _toggleLooping,
                                  ),
                                  if (showTimeText) ...[
                                    const SizedBox(width: AppSpacing.xs),
                                    Expanded(
                                      child: Text(
                                        '${_formatDuration(value.position)} / ${_formatDuration(value.duration)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.caption2
                                            .tabularFigures()
                                            .copyWith(
                                              color: AppColors.textOnDark,
                                            ),
                                      ),
                                    ),
                                  ] else
                                    const Spacer(),
                                  SleraIconButton.ghost(
                                    size: SleraIconButtonSize.small,
                                    appIcon: value.volume > 0
                                        ? AppIcons.volumeOn
                                        : AppIcons.volumeOff,
                                    iconColor: AppColors.textOnDark,
                                    tooltip: value.volume > 0
                                        ? t?.videoMuteTooltip
                                        : t?.videoUnmuteTooltip,
                                    onPressed: () {
                                      setState(() {
                                        controller.setVolume(
                                          value.volume > 0 ? 0.0 : 1.0,
                                        );
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}


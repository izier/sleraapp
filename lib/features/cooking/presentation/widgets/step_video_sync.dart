import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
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
  final double? height;

  @override
  State<StepVideoSync> createState() => StepVideoSyncState();
}

class StepVideoSyncState extends State<StepVideoSync> {
  int _currentPage = 0;
  int _ytReplayToken = 0;
  late final PageController _mediaPageController;
  final _videoPlayerKey = GlobalKey<_StepVideoPlayerState>();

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
    if (_videoPlayerKey.currentState != null) {
      _videoPlayerKey.currentState!.playVideo();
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
    final mediaHeight =
        widget.height ?? (MediaQuery.sizeOf(context).width < 380 ? 210.0 : 240.0);

    return Column(
      children: [
        SizedBox(
          height: mediaHeight,
          child: PageView.builder(
            controller: _mediaPageController,
            itemCount: totalItems,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              if (index < totalImages) {
                // Render image
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: RecipeImage(
                    url: widget.imageUrls[index],
                    width: double.infinity,
                    height: mediaHeight,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                  ),
                );
              } else {
                // Render video or YouTube step clip
                final videoUrl = effectiveVideos[index - totalImages];
                final youtubeVideoId = extractYouTubeVideoId(videoUrl);
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: youtubeVideoId != null
                      ? StepYouTubeEmbed(
                          videoId: youtubeVideoId,
                          startSeconds: widget.videoTimestamp,
                          endSeconds: widget.videoEndTimestamp,
                          replayToken: _ytReplayToken,
                          enforceClipEnd: widget.enforceClipEnd,
                          autoActivate: widget.autoActivateEmbed,
                        )
                      : _StepVideoPlayer(
                          key: index == _currentPage ? _videoPlayerKey : null,
                          url: videoUrl,
                          videoTimestamp: widget.videoTimestamp,
                          videoEndTimestamp: widget.videoEndTimestamp,
                          enforceClipEnd: widget.enforceClipEnd,
                        ),
                );
              }
            },
          ),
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
  });

  final String url;
  final int? videoTimestamp;
  final int? videoEndTimestamp;
  final bool enforceClipEnd;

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
            top: AppSpacing.sm,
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


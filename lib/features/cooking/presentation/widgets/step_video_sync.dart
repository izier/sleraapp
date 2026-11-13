import 'dart:io';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../../../app/theme/tokens/app_colors.dart';
import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/media/recipe_image.dart';

class StepVideoSync extends StatefulWidget {
  const StepVideoSync({
    super.key,
    required this.imageUrls,
    required this.videoUrls,
    this.videoTimestamp,
    this.fallbackVideoUrl,
  });

  final List<String> imageUrls;
  final List<String> videoUrls;
  final int? videoTimestamp;
  final String? fallbackVideoUrl;

  @override
  State<StepVideoSync> createState() => StepVideoSyncState();
}

class StepVideoSyncState extends State<StepVideoSync> {
  int _currentPage = 0;
  late final PageController _mediaPageController;
  final _videoPlayerKey = GlobalKey<_StepVideoPlayerState>();

  List<String> get _effectiveVideoUrls {
    if (widget.videoUrls.isNotEmpty) {
      return widget.videoUrls;
    }
    if (widget.fallbackVideoUrl != null && widget.fallbackVideoUrl!.trim().isNotEmpty) {
      return [widget.fallbackVideoUrl!.trim()];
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
    _videoPlayerKey.currentState?.playVideo();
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
    final mediaHeight = MediaQuery.sizeOf(context).width < 380 ? 210.0 : 240.0;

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
                // Render video
                final videoUrl = effectiveVideos[index - totalImages];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: _StepVideoPlayer(
                    key: index == _currentPage ? _videoPlayerKey : null,
                    url: videoUrl,
                    videoTimestamp: widget.videoTimestamp,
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
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                icon: const Icon(CupertinoIcons.chevron_left, size: 16),
                onPressed: _currentPage > 0
                    ? () {
                        _mediaPageController.previousPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
              ),
              const SizedBox(width: 4),
              ...List.generate(totalItems, (index) {
                return GestureDetector(
                  onTap: () {
                    _mediaPageController.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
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
              const SizedBox(width: 4),
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                icon: const Icon(CupertinoIcons.chevron_right, size: 16),
                onPressed: _currentPage < totalItems - 1
                    ? () {
                        _mediaPageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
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
  });

  final String url;
  final int? videoTimestamp;

  @override
  State<_StepVideoPlayer> createState() => _StepVideoPlayerState();
}

class _StepVideoPlayerState extends State<_StepVideoPlayer> {
  VideoPlayerController? _controller;
  bool _hasError = false;
  bool _showControls = true;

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

  Future<void> _initializePlayer() async {
    final uri = Uri.tryParse(widget.url);
    final isNetwork =
        widget.url.startsWith('http://') || widget.url.startsWith('https://');

    try {
      if (isNetwork && uri != null) {
        _controller = VideoPlayerController.networkUrl(uri);
      } else {
        _controller = VideoPlayerController.file(File(widget.url));
      }
      await _controller!.initialize();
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

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _togglePlay() {
    if (_controller == null || !_controller!.value.isInitialized) return;
    setState(() {
      if (_controller!.value.isPlaying) {
        _controller!.pause();
        _showControls = true;
      } else {
        _controller!.play();
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted && _controller!.value.isPlaying) {
            setState(() => _showControls = false);
          }
        });
      }
    });
  }

  String _formatTimestamp(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    final mStr = m.toString().padLeft(2, '0');
    final sStr = s.toString().padLeft(2, '0');
    return '$mStr:$sStr';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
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
            Icon(
              CupertinoIcons.exclamationmark_triangle_fill,
              color: theme.colorScheme.onErrorContainer,
              size: 32,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              t.errorPlayingVideo,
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
                child: IconButton(
                  iconSize: 48,
                  icon: Icon(
                    controller.value.isPlaying
                        ? CupertinoIcons.pause_circle_fill
                        : CupertinoIcons.play_circle_fill,
                    color: AppColors.textOnDark,
                  ),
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
          // Step Video Timestamp Chip Badge
          if (widget.videoTimestamp != null && widget.videoTimestamp! > 0)
            Positioned(
              top: AppSpacing.sm,
              left: AppSpacing.sm,
              child: AnimatedOpacity(
                opacity: _showControls ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: IgnorePointer(
                  ignoring: !_showControls,
                  child: GestureDetector(
                    onTap: () {
                      _controller?.seekTo(
                        Duration(seconds: widget.videoTimestamp!),
                      );
                    },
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
                          const Icon(
                            CupertinoIcons.timer,
                            color: AppColors.warning,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatTimestamp(widget.videoTimestamp!),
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
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.overlayMid,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    iconSize: 18,
                    icon: Icon(
                      controller.value.volume > 0
                          ? CupertinoIcons.volume_up
                          : CupertinoIcons.volume_mute,
                      color: AppColors.textOnDark,
                    ),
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
          ),
        ],
      ),
    );
  }
}


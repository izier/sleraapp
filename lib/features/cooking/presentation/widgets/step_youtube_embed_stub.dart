import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import 'step_youtube_embed.dart';

class StepYouTubeEmbedImpl extends StatefulWidget {
  const StepYouTubeEmbedImpl({
    super.key,
    required this.videoId,
    this.startSeconds,
    this.endSeconds,
    this.autoplay = false,
    this.replayToken = 0,
    this.pauseToken = 0,
    this.enforceClipEnd = true,
    this.autoActivate = false,
    this.fullscreenMode = false,
    this.allowHorizontalDragGestures = true,
    this.showTimestampBadge = true,
    this.borderRadius,
    this.onActivated,
  });

  final String videoId;
  final int? startSeconds;
  final int? endSeconds;
  final bool autoplay;
  final int replayToken;
  final int pauseToken;
  final bool enforceClipEnd;
  final bool autoActivate;
  final bool fullscreenMode;
  final bool allowHorizontalDragGestures;
  final bool showTimestampBadge;
  final BorderRadius? borderRadius;
  final VoidCallback? onActivated;

  @override
  State<StepYouTubeEmbedImpl> createState() => _StepYouTubeEmbedImplState();
}

class _StepYouTubeEmbedImplState extends State<StepYouTubeEmbedImpl> {
  static const _appOrigin = 'https://sleraapp.web.app';
  static const _fullscreenRecognizers = <Factory<OneSequenceGestureRecognizer>>{
    Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
  };
  static const _inlineWithHorizontalRecognizers =
      <Factory<OneSequenceGestureRecognizer>>{
        Factory<TapGestureRecognizer>(TapGestureRecognizer.new),
        Factory<LongPressGestureRecognizer>(LongPressGestureRecognizer.new),
        Factory<HorizontalDragGestureRecognizer>(
          HorizontalDragGestureRecognizer.new,
        ),
      };
  static const _inlineNoHorizontalRecognizers =
      <Factory<OneSequenceGestureRecognizer>>{
        Factory<TapGestureRecognizer>(TapGestureRecognizer.new),
        Factory<LongPressGestureRecognizer>(LongPressGestureRecognizer.new),
      };

  WebViewController? _controller;
  late bool _activated;
  bool _webViewUnavailable = false;
  bool _pageLoaded = false;
  int? _pendingSeekSeconds;
  bool _pendingAutoPlay = false;
  bool _pendingPause = false;

  @override
  void initState() {
    super.initState();
    _activated = widget.autoActivate || widget.autoplay;
    if (_activated) {
      _initWebView(autoplay: widget.autoplay);
    }
  }

  @override
  void dispose() {
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      try {
        controller.loadRequest(Uri.parse('about:blank'));
      } on Object {
        // Ignore teardown errors when platform WebView is already detached.
      }
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant StepYouTubeEmbedImpl oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.videoId != widget.videoId ||
        oldWidget.enforceClipEnd != widget.enforceClipEnd ||
        (widget.enforceClipEnd && oldWidget.endSeconds != widget.endSeconds)) {
      if (_activated) {
        _initWebView(autoplay: widget.autoplay);
      }
      return;
    }

    final startChanged = oldWidget.startSeconds != widget.startSeconds;
    final replayChanged = oldWidget.replayToken != widget.replayToken;
    final pauseChanged = oldWidget.pauseToken != widget.pauseToken;
    if (replayChanged && !_activated) {
      _activateInlinePlayer(autoplay: true, notify: false);
      return;
    }

    if (widget.autoActivate && !_activated) {
      _activateInlinePlayer(autoplay: widget.autoplay, notify: false);
      return;
    }

    if (_activated && _controller != null && pauseChanged && !replayChanged) {
      _pauseInPlayer();
      return;
    }

    if (_activated && _controller != null && (startChanged || replayChanged)) {
      _seekInPlayer(widget.startSeconds ?? 0, play: replayChanged);
    }
  }

  void _activateInlinePlayer({bool autoplay = true, bool notify = true}) {
    setState(() => _activated = true);
    _initWebView(autoplay: autoplay);
    if (notify) {
      widget.onActivated?.call();
    }
  }

  void _pauseInPlayer() {
    final controller = _controller;
    if (controller == null) return;
    if (!_pageLoaded) {
      _pendingAutoPlay = false;
      _pendingPause = true;
      return;
    }
    controller.runJavaScript('''
      (function() {
        var player = document.getElementById('movie_player');
        var video = document.querySelector('video');
        if (player && typeof player.pauseVideo === 'function') {
          player.pauseVideo();
        } else if (video && typeof video.pause === 'function') {
          video.pause();
        }
      })();
    ''');
  }

  void _seekInPlayer(int seconds, {bool play = false}) {
    final controller = _controller;
    if (controller == null) return;
    final safeSeconds = seconds < 0 ? 0 : seconds;
    if (play) {
      _pendingPause = false;
    }
    if (!_pageLoaded) {
      _pendingSeekSeconds = safeSeconds;
      _pendingAutoPlay = _pendingAutoPlay || play;
      return;
    }
    final playScript = play
        ? "if (player && typeof player.playVideo === 'function') { player.playVideo(); } else if (video && typeof video.play === 'function') { video.play(); }"
        : '';
    controller.runJavaScript('''
      (function() {
        var sec = $safeSeconds;
        var player = document.getElementById('movie_player');
        var video = document.querySelector('video');
        if (player && typeof player.seekTo === 'function') {
          player.seekTo(sec, true);
        } else if (video) {
          video.currentTime = sec;
        }
        $playScript
      })();
    ''');
  }

  void _initWebView({required bool autoplay}) {
    try {
      _pageLoaded = false;
      _pendingSeekSeconds = null;
      _pendingAutoPlay = false;
      _pendingPause = false;

      final controller = _controller ?? WebViewController();
      if (_controller == null) {
        controller
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(AppColors.bgDark)
          ..setNavigationDelegate(
            NavigationDelegate(
              onNavigationRequest: (request) {
                final uri = Uri.tryParse(request.url);
                if (uri == null) return NavigationDecision.prevent;
                if (uri.scheme == 'about' || uri.scheme == 'data') {
                  return NavigationDecision.navigate;
                }
                final host = uri.host.toLowerCase();
                final isYouTubeEmbedHost =
                    host.contains('youtube.com') ||
                    host.contains('youtube-nocookie.com');
                // Allow /embed/ main frames and non-main-frame subresources; prevent leaving to watch pages.
                if (isYouTubeEmbedHost && uri.path.startsWith('/embed/')) {
                  return NavigationDecision.navigate;
                }
                if (!request.isMainFrame) {
                  return NavigationDecision.navigate;
                }
                return NavigationDecision.prevent;
              },
              onPageFinished: (_) {
                _pageLoaded = true;
                final pending = _pendingSeekSeconds;
                if (pending != null) {
                  final shouldPlay = _pendingAutoPlay;
                  final shouldPause = _pendingPause && !shouldPlay;
                  _pendingSeekSeconds = null;
                  _pendingAutoPlay = false;
                  _pendingPause = false;
                  _seekInPlayer(pending, play: shouldPlay);
                  if (shouldPause) {
                    _pauseInPlayer();
                  }
                } else if (_pendingPause) {
                  _pendingPause = false;
                  _pauseInPlayer();
                }
              },
            ),
          );
        if (controller.platform case final AndroidWebViewController android) {
          android.setMediaPlaybackRequiresUserGesture(false);
        }
        _controller = controller;
      }

      final embedUrl = buildYouTubeClipEmbedUrl(
        videoId: widget.videoId,
        startSeconds: widget.startSeconds,
        endSeconds: widget.endSeconds,
        autoplay: autoplay,
        enforceClipEnd: widget.enforceClipEnd,
        origin: _appOrigin,
      );
      controller.loadRequest(
        Uri.parse(embedUrl),
        headers: const {'Referer': '$_appOrigin/'},
      );
    } on Object {
      // Widget test VM harness lacks a registered WebViewPlatform implementation.
      _webViewUnavailable = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final thumbnailUrl = 'https://i.ytimg.com/vi/${widget.videoId}/hqdefault.jpg';
    final hasClipRange =
        (widget.startSeconds != null && widget.startSeconds! > 0) ||
        (widget.enforceClipEnd &&
            widget.endSeconds != null &&
            widget.endSeconds! > (widget.startSeconds ?? 0));

    if (_activated && _controller != null && !_webViewUnavailable) {
      final gestureRecognizers = widget.fullscreenMode
          ? _fullscreenRecognizers
          : (widget.allowHorizontalDragGestures
                ? _inlineWithHorizontalRecognizers
                : _inlineNoHorizontalRecognizers);
      final webViewKey = ValueKey<Object>(_controller!);
      final webViewWidget = RepaintBoundary(
        child: WebViewWidget(
          key: webViewKey,
          controller: _controller!,
          gestureRecognizers: gestureRecognizers,
        ),
      );

      final effectiveRadius =
          widget.borderRadius ??
          (widget.fullscreenMode
              ? BorderRadius.zero
              : BorderRadius.circular(AppRadius.xl));

      return ClipRRect(
        clipBehavior: effectiveRadius != BorderRadius.zero
            ? Clip.antiAlias
            : Clip.none,
        borderRadius: effectiveRadius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            webViewWidget,
            if (widget.showTimestampBadge && hasClipRange)
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.sm,
                child: IgnorePointer(
                  child: _YouTubeTimestampBadge(
                    startSeconds: widget.startSeconds,
                    endSeconds: widget.enforceClipEnd
                        ? widget.endSeconds
                        : null,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final effectiveRadius =
        widget.borderRadius ??
        (widget.fullscreenMode
            ? BorderRadius.zero
            : BorderRadius.circular(AppRadius.xl));

    return Material(
      color: AppColors.bgDark,
      borderRadius: effectiveRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _activateInlinePlayer(autoplay: true),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RecipeImage(
              url: thumbnailUrl,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
            ),
            Container(color: AppColors.overlayMid),
            Center(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.bgDark.withValues(alpha: 0.78),
                  shape: BoxShape.circle,
                ),
                child: const AppIcon(
                  AppIcons.play,
                  selected: true,
                  color: AppColors.textOnDark,
                  size: AppIconSize.feature,
                ),
              ),
            ),
            if (widget.showTimestampBadge && hasClipRange)
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.sm,
                child: _YouTubeTimestampBadge(
                  startSeconds: widget.startSeconds,
                  endSeconds: widget.enforceClipEnd
                      ? widget.endSeconds
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _YouTubeTimestampBadge extends StatelessWidget {
  const _YouTubeTimestampBadge({this.startSeconds, this.endSeconds});

  final int? startSeconds;
  final int? endSeconds;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.overlayMid,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: AppColors.overlaySubtleWhite, width: 0.5),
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
            formatClipTimestampRange(startSeconds, endSeconds),
            style: AppTypography.caption2Emphasized
                .tabularFigures()
                .copyWith(color: AppColors.textOnDark),
          ),
        ],
      ),
    );
  }
}

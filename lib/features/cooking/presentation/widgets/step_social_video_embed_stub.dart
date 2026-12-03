import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import 'step_social_video_embed.dart';
import 'step_youtube_embed.dart';

class StepSocialVideoEmbedImpl extends StatefulWidget {
  const StepSocialVideoEmbedImpl({
    super.key,
    required this.videoRef,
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

  final SocialVideoRef videoRef;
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
  State<StepSocialVideoEmbedImpl> createState() =>
      _StepSocialVideoEmbedImplState();
}

class _StepSocialVideoEmbedImplState extends State<StepSocialVideoEmbedImpl> {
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
  bool _embedLoadError = false;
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
  void didUpdateWidget(covariant StepSocialVideoEmbedImpl oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.videoRef.platform != widget.videoRef.platform ||
        oldWidget.videoRef.id != widget.videoRef.id) {
      if (_activated) {
        _initWebView(autoplay: widget.autoplay);
      }
      return;
    }

    if (!widget.videoRef.supportsJsTimestampSeek) return;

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
      _sendTikTokCommand('pause');
      return;
    }

    if (_activated && _controller != null && (startChanged || replayChanged)) {
      _seekTikTok(widget.startSeconds ?? 0, play: replayChanged);
    }
  }

  void _activateInlinePlayer({bool autoplay = true, bool notify = true}) {
    setState(() {
      _activated = true;
      _embedLoadError = false;
    });
    _initWebView(autoplay: autoplay);
    if (notify) {
      widget.onActivated?.call();
    }
  }

  void _sendTikTokCommand(String type, {int? value}) {
    final controller = _controller;
    if (controller == null || !widget.videoRef.supportsJsTimestampSeek) return;
    if (!_pageLoaded) {
      if (type == 'pause') {
        _pendingAutoPlay = false;
        _pendingPause = true;
      }
      return;
    }
    final payload = value != null
        ? '{"x-tiktok-player":true,"type":"$type","value":$value}'
        : '{"x-tiktok-player":true,"type":"$type"}';
    controller.runJavaScript('''
      (function() {
        var f = document.getElementById('slera-social-frame');
        if (f && f.contentWindow) {
          f.contentWindow.postMessage($payload, 'https://www.tiktok.com');
        }
      })();
    ''');
  }

  void _seekTikTok(int seconds, {bool play = false}) {
    final safeSeconds = seconds < 0 ? 0 : seconds;
    if (play) {
      _pendingPause = false;
    }
    if (!_pageLoaded) {
      _pendingSeekSeconds = safeSeconds;
      _pendingAutoPlay = _pendingAutoPlay || play;
      return;
    }
    _sendTikTokCommand('seekTo', value: safeSeconds);
    if (play) {
      _sendTikTokCommand('play');
    }
  }

  String _embedUrl({required bool autoplay}) {
    return switch (widget.videoRef.platform) {
      SocialVideoPlatform.tiktok => buildTikTokPlayerEmbedUrl(
        widget.videoRef.id,
        autoplay: autoplay,
      ),
      SocialVideoPlatform.instagram => buildInstagramEmbedUrl(
        widget.videoRef.id,
        isReel: widget.videoRef.isInstagramReel,
      ),
    };
  }

  String _tikTokWrapperHtml(String embedUrl) {
    return '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
<style>
  html, body { margin: 0; padding: 0; width: 100%; height: 100%; background: #000; overflow: hidden; }
  iframe { border: none; width: 100%; height: 100%; display: block; }
</style>
</head>
<body>
<iframe id="slera-social-frame" src="$embedUrl" allow="autoplay; encrypted-media; fullscreen" allowfullscreen></iframe>
</body>
</html>
''';
  }

  void _initWebView({required bool autoplay}) {
    try {
      _pageLoaded = false;
      _embedLoadError = false;
      _pendingSeekSeconds = widget.videoRef.supportsJsTimestampSeek
          ? widget.startSeconds
          : null;
      _pendingAutoPlay = autoplay;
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
                final isTikTokEmbed =
                    host.contains('tiktok.com') &&
                    (uri.path.startsWith('/player/') ||
                        uri.path.startsWith('/embed/'));
                final isInstagramEmbed =
                    host.contains('instagram.com') &&
                    uri.path.contains('/embed');
                if (isTikTokEmbed || isInstagramEmbed) {
                  return NavigationDecision.navigate;
                }
                if (!request.isMainFrame) {
                  return NavigationDecision.navigate;
                }
                return NavigationDecision.prevent;
              },
              onWebResourceError: (error) {
                if (error.isForMainFrame == true && mounted) {
                  setState(() => _embedLoadError = true);
                }
              },
              onPageFinished: (_) {
                _pageLoaded = true;
                if (!widget.videoRef.supportsJsTimestampSeek) return;
                final pending = _pendingSeekSeconds;
                if (pending != null) {
                  final shouldPlay = _pendingAutoPlay;
                  final shouldPause = _pendingPause && !shouldPlay;
                  _pendingSeekSeconds = null;
                  _pendingAutoPlay = false;
                  _pendingPause = false;
                  _seekTikTok(pending, play: shouldPlay);
                  if (shouldPause) {
                    _sendTikTokCommand('pause');
                  }
                } else if (_pendingPause) {
                  _pendingPause = false;
                  _sendTikTokCommand('pause');
                }
              },
            ),
          );
        if (controller.platform case final AndroidWebViewController android) {
          android.setMediaPlaybackRequiresUserGesture(false);
        }
        _controller = controller;
      }

      final embedUrl = _embedUrl(autoplay: autoplay);
      if (widget.videoRef.platform == SocialVideoPlatform.tiktok) {
        controller.loadHtmlString(
          _tikTokWrapperHtml(embedUrl),
          baseUrl: 'https://slera.web.app',
        );
      } else {
        controller.loadRequest(
          Uri.parse(embedUrl),
          headers: const {'Referer': 'https://slera.web.app/'},
        );
      }
    } on Object {
      _webViewUnavailable = true;
    }
  }

  Future<void> _openOriginalSource() async {
    final uri = Uri.tryParse(widget.videoRef.originalUrl);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final hasClipRange =
        (widget.startSeconds != null && widget.startSeconds! > 0) ||
        (widget.enforceClipEnd &&
            widget.endSeconds != null &&
            widget.endSeconds! > (widget.startSeconds ?? 0));

    final effectiveRadius =
        widget.borderRadius ??
        (widget.fullscreenMode
            ? BorderRadius.zero
            : BorderRadius.circular(AppRadius.xl));

    final ctaLabel = widget.videoRef.platform == SocialVideoPlatform.tiktok
        ? t.watchOnTikTok
        : t.watchOnInstagram;

    if (_embedLoadError || _webViewUnavailable) {
      return _SocialVideoFallbackCard(
        borderRadius: effectiveRadius,
        ctaLabel: ctaLabel,
        hint: t.socialEmbedFallbackHint,
        startSeconds: widget.startSeconds,
        endSeconds: widget.enforceClipEnd ? widget.endSeconds : null,
        showTimestampBadge: widget.showTimestampBadge && hasClipRange,
        onOpenOriginal: _openOriginalSource,
      );
    }

    if (_activated && _controller != null) {
      final gestureRecognizers = widget.fullscreenMode
          ? _fullscreenRecognizers
          : (widget.allowHorizontalDragGestures
                ? _inlineWithHorizontalRecognizers
                : _inlineNoHorizontalRecognizers);

      return ClipRRect(
        clipBehavior: effectiveRadius != BorderRadius.zero
            ? Clip.antiAlias
            : Clip.none,
        borderRadius: effectiveRadius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: WebViewWidget(
                key: ValueKey<Object>(_controller!),
                controller: _controller!,
                gestureRecognizers: gestureRecognizers,
              ),
            ),
            if (widget.showTimestampBadge && hasClipRange)
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.sm,
                child: IgnorePointer(
                  child: _SocialTimestampBadge(
                    startSeconds: widget.startSeconds,
                    endSeconds: widget.enforceClipEnd
                        ? widget.endSeconds
                        : null,
                  ),
                ),
              ),
            Positioned(
              bottom: AppSpacing.sm,
              right: AppSpacing.sm,
              child: SleraButton.tonal(
                size: SleraButtonSize.small,
                icon: const AppIcon(
                  AppIcons.externalLink,
                  size: AppIconSize.micro,
                ),
                label: t.openOriginalVideo,
                onPressed: _openOriginalSource,
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: ext.surfaceElevatedColor,
      borderRadius: effectiveRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _activateInlinePlayer(autoplay: true),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.bgDark.withValues(alpha: 0.72),
                    AppColors.bgDark.withValues(alpha: 0.92),
                  ],
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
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
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    ctaLabel,
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: AppColors.textOnDark,
                    ),
                  ),
                ],
              ),
            ),
            if (widget.showTimestampBadge && hasClipRange)
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.sm,
                child: _SocialTimestampBadge(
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

class _SocialVideoFallbackCard extends StatelessWidget {
  const _SocialVideoFallbackCard({
    required this.borderRadius,
    required this.ctaLabel,
    required this.hint,
    required this.showTimestampBadge,
    required this.onOpenOriginal,
    this.startSeconds,
    this.endSeconds,
  });

  final BorderRadius borderRadius;
  final String ctaLabel;
  final String hint;
  final bool showTimestampBadge;
  final int? startSeconds;
  final int? endSeconds;
  final VoidCallback onOpenOriginal;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact =
            constraints.maxWidth < 180 || constraints.maxHeight < 220;
        return SleraCard.filled(
          borderRadius: borderRadius.topLeft.x,
          padding: EdgeInsets.all(isCompact ? AppSpacing.sm : AppSpacing.lg),
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(
                        AppIcons.video,
                        size: isCompact
                            ? AppIconSize.inline
                            : AppIconSize.feature,
                        color: ext.primaryText,
                      ),
                      SizedBox(
                        height: isCompact ? AppSpacing.xs : AppSpacing.sm,
                      ),
                      Text(
                        hint,
                        textAlign: TextAlign.center,
                        maxLines: isCompact ? 3 : null,
                        overflow: isCompact ? TextOverflow.ellipsis : null,
                        style: AppTypography.footnote.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                      SizedBox(
                        height: isCompact ? AppSpacing.sm : AppSpacing.md,
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SleraButton.filled(
                          size: SleraButtonSize.small,
                          icon: const AppIcon(
                            AppIcons.externalLink,
                            size: AppIconSize.inline,
                          ),
                          label: ctaLabel,
                          onPressed: onOpenOriginal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (showTimestampBadge)
                Positioned(
                  top: 0,
                  left: 0,
                  child: _SocialTimestampBadge(
                    startSeconds: startSeconds,
                    endSeconds: endSeconds,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SocialTimestampBadge extends StatelessWidget {
  const _SocialTimestampBadge({this.startSeconds, this.endSeconds});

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

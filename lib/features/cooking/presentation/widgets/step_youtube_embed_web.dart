import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/media/web_embed_pointer_guard.dart';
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
  late String _viewId;
  web.HTMLIFrameElement? _iframe;

  @override
  void initState() {
    super.initState();
    WebEmbedPointerGuard.modalOpen.addListener(_syncIframePointerEvents);
    _registerView();
  }

  @override
  void dispose() {
    WebEmbedPointerGuard.modalOpen.removeListener(_syncIframePointerEvents);
    super.dispose();
  }

  void _syncIframePointerEvents() {
    _iframe?.style.pointerEvents = WebEmbedPointerGuard.modalOpen.value
        ? 'none'
        : 'auto';
  }

  @override
  void didUpdateWidget(covariant StepYouTubeEmbedImpl oldWidget) {
    super.didUpdateWidget(oldWidget);
    final requiresReload =
        oldWidget.videoId != widget.videoId ||
        oldWidget.enforceClipEnd != widget.enforceClipEnd ||
        (widget.enforceClipEnd && oldWidget.endSeconds != widget.endSeconds) ||
        oldWidget.autoplay != widget.autoplay;

    if (requiresReload) {
      _registerView();
      return;
    }

    if (oldWidget.startSeconds != widget.startSeconds) {
      _sendCommand('seekTo', [widget.startSeconds ?? 0, true]);
    }

    if (oldWidget.replayToken != widget.replayToken) {
      _sendCommand('seekTo', [widget.startSeconds ?? 0, true]);
      _sendCommand('playVideo', const []);
    } else if (oldWidget.pauseToken != widget.pauseToken) {
      _sendCommand('pauseVideo', const []);
    }
  }

  void _sendCommand(String func, List<Object?> args) {
    final payload = jsonEncode({
      'event': 'command',
      'func': func,
      'args': args,
    });
    _iframe?.contentWindow?.postMessage(payload.toJS, '*'.toJS);
  }

  void _registerView() {
    final embedUrl = buildYouTubeClipEmbedUrl(
      videoId: widget.videoId,
      startSeconds: widget.startSeconds,
      endSeconds: widget.endSeconds,
      autoplay: widget.autoplay || widget.replayToken > 0,
      enforceClipEnd: widget.enforceClipEnd,
    );
    _viewId =
        'yt-clip-${identityHashCode(this)}-${widget.videoId}-${widget.startSeconds ?? 0}-${widget.endSeconds ?? 0}-${widget.enforceClipEnd}-${widget.replayToken}';

    ui_web.platformViewRegistry.registerViewFactory(_viewId, (int id) {
      final wrapper = web.HTMLDivElement()
        ..style.position = 'relative'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.margin = '0'
        ..style.padding = '0'
        ..style.overflow = 'hidden'
        ..style.backgroundColor = '#000';
      final iframe = web.HTMLIFrameElement()
        ..src = embedUrl
        ..style.border = 'none'
        ..style.position = 'absolute'
        ..style.top = '0'
        ..style.left = '0'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.display = 'block'
        ..style.pointerEvents = WebEmbedPointerGuard.modalOpen.value
            ? 'none'
            : 'auto'
        ..allow =
            'accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; fullscreen';
      _iframe = iframe;
      wrapper.appendChild(iframe);
      return wrapper;
    });
  }

  @override
  Widget build(BuildContext context) {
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

    return ClipRRect(
      clipBehavior: effectiveRadius != BorderRadius.zero
          ? Clip.antiAlias
          : Clip.none,
      borderRadius: effectiveRadius,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: WebEmbedPointerGuard.modalOpen,
            builder: (context, isModalOpen, child) {
              return IgnorePointer(ignoring: isModalOpen, child: child!);
            },
            child: HtmlElementView(viewType: _viewId),
          ),
          if (widget.showTimestampBadge && hasClipRange)
            Positioned(
              top: AppSpacing.sm,
              left: AppSpacing.sm,
              child: IgnorePointer(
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
                          widget.startSeconds,
                          widget.enforceClipEnd ? widget.endSeconds : null,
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
        ],
      ),
    );
  }
}

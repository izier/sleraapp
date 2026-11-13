import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../domain/entities/chat_message.dart';

class VoiceNoteBubble extends StatefulWidget {
  const VoiceNoteBubble({
    super.key,
    this.message,
    this.audioUrl,
    this.durationSeconds,
    required this.isCurrentUser,
    this.meta,
  });

  final ChatMessage? message;
  final String? audioUrl;
  final int? durationSeconds;
  final bool isCurrentUser;
  final Widget? meta;

  @override
  State<VoiceNoteBubble> createState() => _VoiceNoteBubbleState();
}

class _VoiceNoteBubbleState extends State<VoiceNoteBubble> {
  static final Map<String, Uint8List> _webAudioBytesCache = {};
  late final AudioPlayer _audioPlayer;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;
  StreamSubscription? _stateSub;

  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _speed = 1.0;
  bool _isLoading = false;

  String? get targetAudioUrl => widget.audioUrl ?? widget.message?.audioUrl;

  int get fallbackDuration =>
      widget.durationSeconds ?? widget.message?.audioDurationSeconds ?? 5;

  @override
  void initState() {
    super.initState();
    _duration = Duration(seconds: fallbackDuration);
    _audioPlayer = AudioPlayer();

    _stateSub = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _isPlaying = state == PlayerState.playing;
        if (state == PlayerState.completed) {
          _position = Duration.zero;
        }
      });
    });

    _positionSub = _audioPlayer.onPositionChanged.listen((pos) {
      if (!mounted) return;
      setState(() => _position = pos);
    });

    _durationSub = _audioPlayer.onDurationChanged.listen((dur) {
      if (!mounted) return;
      if (dur.inMilliseconds > 0) {
        setState(() => _duration = dur);
      }
    });
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _durationSub?.cancel();
    _stateSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _togglePlayPause() async {
    final url = targetAudioUrl;
    if (url == null || url.isEmpty) {
      return;
    }

    try {
      if (_isPlaying) {
        await _audioPlayer.pause();
      } else {
        if (_position >= _duration && _duration > Duration.zero) {
          await _audioPlayer.seek(Duration.zero);
        }
        setState(() => _isLoading = true);
        await _audioPlayer.setPlaybackRate(_speed);

        Source source;
        if (kIsWeb) {
          Uint8List? bytes = _webAudioBytesCache[url];
          if (bytes == null) {
            try {
              final res = await Dio().get<List<int>>(
                url,
                options: Options(responseType: ResponseType.bytes),
              );
              if (res.data != null) {
                bytes = Uint8List.fromList(res.data!);
                _webAudioBytesCache[url] = bytes;
              }
            } catch (dioError) {
              debugPrint(
                '[VoiceNoteBubble] Dio byte fetch failed, falling back to UrlSource: $dioError',
              );
            }
          }

          if (bytes != null) {
            final isWebM =
                bytes.length >= 4 &&
                bytes[0] == 0x1A &&
                bytes[1] == 0x45 &&
                bytes[2] == 0xDF &&
                bytes[3] == 0xA3;
            final mimeType = isWebM ? 'audio/webm' : 'audio/mp4';
            source = BytesSource(bytes, mimeType: mimeType);
          } else {
            source = UrlSource(url);
          }
        } else {
          source = UrlSource(url);
        }

        await _audioPlayer.play(source);
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      debugPrint('[VoiceNoteBubble] Error playing audio: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _toggleSpeed() async {
    final nextSpeed = _speed == 1.0
        ? 1.5
        : _speed == 1.5
        ? 2.0
        : 1.0;
    setState(() => _speed = nextSpeed);
    try {
      await _audioPlayer.setPlaybackRate(nextSpeed);
    } catch (_) {}
  }

  Future<void> _seekToRatio(double ratio) async {
    if (_duration <= Duration.zero) return;
    final targetMs = (_duration.inMilliseconds * ratio.clamp(0.0, 1.0)).round();
    final targetDuration = Duration(milliseconds: targetMs);
    try {
      await _audioPlayer.seek(targetDuration);
    } catch (_) {}
  }

  String _formatDuration(Duration d) {
    final sec = d.inSeconds;
    final m = (sec ~/ 60).toString();
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    final isDark = theme.brightness == Brightness.dark;
    final totalSec = _duration.inSeconds > 0
        ? _duration.inSeconds
        : fallbackDuration;
    final currentRatio = totalSec > 0
        ? (_position.inMilliseconds /
                  (_duration.inMilliseconds > 0
                      ? _duration.inMilliseconds
                      : totalSec * 1000))
              .clamp(0.0, 1.0)
        : 0.0;

    final bubbleColor = widget.isCurrentUser
        ? (isDark ? AppColors.primaryDarker : AppColors.primarySurface)
        : (isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt);
    final textColor = widget.isCurrentUser
        ? (isDark ? AppColors.textOnPrimary : AppColors.primaryDarker)
        : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary);
    final activeWaveColor = widget.isCurrentUser
        ? (isDark ? AppColors.textOnPrimary : AppColors.primary)
        : AppColors.primary;
    final inactiveWaveColor = widget.isCurrentUser
        ? (isDark
              ? AppColors.textOnPrimary.withValues(alpha: 0.35)
              : AppColors.primary.withValues(alpha: 0.28))
        : (isDark
              ? AppColors.textSecondaryDark.withValues(alpha: 0.35)
              : AppColors.textSecondary.withValues(alpha: 0.35));

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 300),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: widget.isCurrentUser
              ? AppColors.primary.withValues(alpha: 0.22)
              : (isDark ? AppColors.dividerDark : AppColors.dividerLight),
        ),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.message?.isViewOnce == true ||
              widget.message?.ephemeralSeconds != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.xs),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xs / 2,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon.svg(
                    widget.message?.isViewOnce == true
                        ? SleraIcons.viewfinder_circle_fill
                        : SleraIcons.timer,
                    size: AppIconSize.inline,
                    color: activeWaveColor,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    widget.message?.isViewOnce == true
                        ? t.viewOnce
                        : '${widget.message?.ephemeralSeconds}s',
                    style: AppTypography.caption2.copyWith(
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
          Row(
            children: [
              // Play/Pause circular button
              GestureDetector(
                onTap: _togglePlayPause,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: _isLoading
                      ? const AppleLoadingIndicator(
                          size: 16,
                          color: AppColors.textOnPrimary,
                        )
                      : AppIcon.svg(
                          _isPlaying
                              ? SleraIcons.pauseFill
                              : SleraIcons.playFill,
                          color: AppColors.textOnPrimary,
                          size: AppIconSize.control,
                        ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),

              // Interactive Real Waveform Bars & Scrubber
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final rawAmps =
                        widget.message?.voiceAmplitudes ?? const <double>[];
                    final barCount = (constraints.maxWidth / 5.5).floor().clamp(
                      18,
                      50,
                    );
                    final List<double> amplitudes;
                    if (rawAmps.isNotEmpty) {
                      if (rawAmps.length == barCount) {
                        amplitudes = rawAmps;
                      } else {
                        final step = rawAmps.length / barCount;
                        amplitudes = List.generate(barCount, (i) {
                          final idx = (i * step).floor().clamp(
                            0,
                            rawAmps.length - 1,
                          );
                          return rawAmps[idx].clamp(0.12, 1.0);
                        });
                      }
                    } else {
                      final defaultHeights = [
                        0.25,
                        0.45,
                        0.7,
                        0.55,
                        0.9,
                        0.5,
                        0.35,
                        0.65,
                        0.85,
                        1.0,
                        0.55,
                        0.35,
                        0.7,
                        0.9,
                        0.65,
                        0.45,
                        0.8,
                        0.95,
                        0.7,
                        0.5,
                        0.35,
                        0.55,
                        0.75,
                        0.4,
                        0.6,
                        0.3,
                      ];
                      amplitudes = List.generate(
                        barCount,
                        (i) => defaultHeights[i % defaultHeights.length],
                      );
                    }

                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragUpdate: (details) {
                        final ratio =
                            details.localPosition.dx / constraints.maxWidth;
                        _seekToRatio(ratio);
                      },
                      onTapDown: (details) {
                        final ratio =
                            details.localPosition.dx / constraints.maxWidth;
                        _seekToRatio(ratio);
                      },
                      child: SizedBox(
                        height: 34,
                        child: Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(barCount, (index) {
                                final norm = amplitudes[index];
                                final barHeight = (norm * 28.0).clamp(
                                  4.0,
                                  28.0,
                                );
                                final barProgress = (index + 0.5) / barCount;
                                final isFilled = barProgress <= currentRatio;

                                return Container(
                                  width: 2.5,
                                  height: barHeight,
                                  decoration: BoxDecoration(
                                    color: isFilled
                                        ? activeWaveColor
                                        : inactiveWaveColor,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                );
                              }),
                            ),
                            // Scrubbing Thumb Line
                            if (currentRatio > 0.0)
                              Positioned(
                                left: (constraints.maxWidth * currentRatio - 1)
                                    .clamp(0.0, constraints.maxWidth - 2),
                                top: 2,
                                bottom: 2,
                                child: Container(
                                  width: 2.5,
                                  decoration: BoxDecoration(
                                    color: activeWaveColor,
                                    borderRadius: BorderRadius.circular(1),
                                    boxShadow: [
                                      BoxShadow(
                                        color: activeWaveColor.withValues(
                                          alpha: 0.5,
                                        ),
                                        blurRadius: 3,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.xs),

              // Playback Speed Toggle (1.0x / 1.5x / 2.0x)
              GestureDetector(
                onTap: _toggleSpeed,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xs / 2,
                  ),
                  decoration: BoxDecoration(
                    color: textColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    '${_speed}x',
                    style: AppTypography.caption2.copyWith(
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),

          // Duration display & Integrated Metadata
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '${_formatDuration(_position)} / ${_formatDuration(_duration > Duration.zero ? _duration : Duration(seconds: fallbackDuration))}',
                style: AppTypography.caption2.copyWith(
                  fontWeight: FontWeight.w500,
                  color: textColor.withValues(alpha: 0.8),
                ),
              ),
              if (widget.meta != null) widget.meta!,
            ],
          ),
        ],
      ),
    );
  }
}

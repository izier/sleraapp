import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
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
      // If no URL (e.g. testing), simulate basic progress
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
        ? (isDark
              ? theme.colorScheme.primaryContainer.withValues(alpha: 0.8)
              : theme.colorScheme.primaryContainer)
        : (isDark
              ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.8)
              : theme.colorScheme.surfaceContainerHighest);
    final textColor = widget.isCurrentUser
        ? (isDark ? Colors.white : theme.colorScheme.onPrimaryContainer)
        : (isDark ? AppColors.textOnDark : AppColors.textPrimary);
    final activeWaveColor = widget.isCurrentUser
        ? (isDark ? Colors.white : theme.colorScheme.primary)
        : theme.colorScheme.primary;
    final inactiveWaveColor = widget.isCurrentUser
        ? (isDark
              ? Colors.white.withValues(alpha: 0.35)
              : theme.colorScheme.primary.withValues(alpha: 0.28))
        : (isDark
              ? AppColors.textSecondaryDark.withValues(alpha: 0.35)
              : AppColors.textSecondary.withValues(alpha: 0.35));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 300),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: widget.isCurrentUser
              ? theme.colorScheme.primary.withValues(alpha: 0.2)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? AppColors.overlayDark : AppColors.overlayLight)
                .withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.message?.isViewOnce == true ||
              widget.message?.ephemeralSeconds != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.message?.isViewOnce == true
                        ? CupertinoIcons.viewfinder_circle_fill
                        : CupertinoIcons.timer,
                    size: 13,
                    color: activeWaveColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    widget.message?.isViewOnce == true
                        ? 'View Once'
                        : '⏱️ ${widget.message?.ephemeralSeconds}s',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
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
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: _isLoading
                      ? const CupertinoActivityIndicator(
                          color: AppColors.textOnPrimary,
                          radius: 10,
                        )
                      : Icon(
                          _isPlaying
                              ? CupertinoIcons.pause_fill
                              : CupertinoIcons.play_fill,
                          color: AppColors.textOnPrimary,
                          size: 18,
                        ),
                ),
              ),
              const SizedBox(width: 10),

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
              const SizedBox(width: 8),

              // Playback Speed Toggle (1.0x / 1.5x / 2.0x)
              GestureDetector(
                onTap: _toggleSpeed,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: widget.isCurrentUser
                        ? (isDark
                              ? Colors.white.withValues(alpha: 0.15)
                              : theme.colorScheme.onPrimaryContainer.withValues(
                                  alpha: 0.12,
                                ))
                        : (isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : theme.colorScheme.onSurface.withValues(
                                  alpha: 0.06,
                                )),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_speed}x',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Duration display & Integrated Metadata
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '${_formatDuration(_position)} / ${_formatDuration(_duration > Duration.zero ? _duration : Duration(seconds: fallbackDuration))}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: textColor.withValues(alpha: isDark ? 0.85 : 0.75),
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

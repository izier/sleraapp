import 'dart:async';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/media/voice_recording_service.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';

class VoiceNoteRecorderWidget extends StatefulWidget {
  const VoiceNoteRecorderWidget({
    super.key,
    required this.onRecordingComplete,
    required this.onCancel,
  });

  final ValueChanged<VoiceRecordingResult> onRecordingComplete;
  final VoidCallback onCancel;

  @override
  State<VoiceNoteRecorderWidget> createState() =>
      _VoiceNoteRecorderWidgetState();
}

class _VoiceNoteRecorderWidgetState extends State<VoiceNoteRecorderWidget>
    with SingleTickerProviderStateMixin {
  late final VoiceRecordingService _recordingService;
  late final AudioPlayer _audioPlayer;
  late final AnimationController _pulseAnimController;

  Timer? _timer;
  Timer? _amplitudeTimer;
  StreamSubscription? _amplitudeSub;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;
  StreamSubscription? _playerStateSub;

  final ValueNotifier<int> _secondsNotifier = ValueNotifier<int>(0);
  DateTime? _lastStreamAmplitudeAt;
  bool _isInitializing = true;
  String? _errorMessage;
  bool _isPermanentlyDenied = false;

  // Active waveform amplitudes (sliding window of 16 normalized floats)
  final ValueNotifier<List<double>> _liveAmplitudesNotifier =
      ValueNotifier<List<double>>(List.filled(16, 0.2));
  final List<double> _fullRecordedAmplitudes = [];

  // Preview Mode State
  bool _isPreviewMode = false;
  VoiceRecordingResult? _recordingResult;

  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _speed = 1.0;

  // Ephemeral settings
  final bool _isViewOnce = false;
  int? _ephemeralSeconds;

  @override
  void initState() {
    super.initState();
    _recordingService = VoiceRecordingService();
    _audioPlayer = AudioPlayer();

    _pulseAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _initPlayerListeners();
    _initAndStartRecording();
  }

  void _initPlayerListeners() {
    _playerStateSub = _audioPlayer.onPlayerStateChanged.listen((state) {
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

  double _normalizeAmplitude(double currentDb) {
    if (currentDb.isNaN || currentDb.isInfinite || currentDb <= -60.0) {
      return 0.15;
    }
    final scaled = ((currentDb + 48.0) / 42.0).clamp(0.15, 1.0);
    return scaled;
  }

  Future<void> _initAndStartRecording() async {
    try {
      if (!kIsWeb) {
        final status = await Permission.microphone.status;
        if (status.isPermanentlyDenied) {
          if (mounted) {
            setState(() {
              _isPermanentlyDenied = true;
              _errorMessage = 'Microphone permission required';
              _isInitializing = false;
            });
          }
          return;
        }
        if (!status.isGranted) {
          final res = await Permission.microphone.request();
          if (res.isPermanentlyDenied) {
            if (mounted) {
              setState(() {
                _isPermanentlyDenied = true;
                _errorMessage = 'Microphone permission required';
                _isInitializing = false;
              });
            }
            return;
          }
          if (!res.isGranted) {
            if (mounted) {
              setState(() {
                _isPermanentlyDenied = false;
                _errorMessage = 'Microphone permission required';
                _isInitializing = false;
              });
            }
            return;
          }
        }
      }

      final path = await _recordingService.startRecording();
      if (path == null) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Could not access microphone';
            _isInitializing = false;
          });
        }
        return;
      }

      if (!mounted) return;

      setState(() {
        _isPermanentlyDenied = false;
        _errorMessage = null;
        _isInitializing = false;
      });

      _startTimers();
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Microphone permission required';
          _isInitializing = false;
        });
      }
    }
  }

  void _startTimers() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        _secondsNotifier.value++;
      }
    });

    _amplitudeSub?.cancel();
    _amplitudeSub = _recordingService
        .onAmplitudeChanged(const Duration(milliseconds: 80))
        .listen((amp) {
          _lastStreamAmplitudeAt = DateTime.now();
          _updateAmplitude(amp.current);
        });

    _amplitudeTimer?.cancel();
    _amplitudeTimer = Timer.periodic(const Duration(milliseconds: 75), (
      _,
    ) async {
      if (!mounted || _isPreviewMode) return;
      final lastStreamAt = _lastStreamAmplitudeAt;
      if (lastStreamAt != null &&
          DateTime.now().difference(lastStreamAt).inMilliseconds < 150) {
        return;
      }
      final amp = await _recordingService.getAmplitude();
      _updateAmplitude(amp.current);
    });
  }

  void _updateAmplitude(double db) {
    if (!mounted || _isPreviewMode) return;
    final norm = _normalizeAmplitude(db);
    final next = List<double>.of(_liveAmplitudesNotifier.value);
    if (next.isNotEmpty) {
      next.removeAt(0);
    }
    next.add(norm);
    _liveAmplitudesNotifier.value = next;
    _fullRecordedAmplitudes.add(norm);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _amplitudeTimer?.cancel();
    _amplitudeSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _playerStateSub?.cancel();
    _pulseAnimController.dispose();
    _secondsNotifier.dispose();
    _liveAmplitudesNotifier.dispose();
    _audioPlayer.dispose();
    _recordingService.deleteFile(_recordingResult?.path);
    _recordingService.dispose();
    super.dispose();
  }

  String _formatDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  List<double> _getResampledWaveform(int targetBarCount) {
    if (_fullRecordedAmplitudes.isEmpty) {
      return List.filled(targetBarCount, 0.2);
    }
    if (_fullRecordedAmplitudes.length <= targetBarCount) {
      final res = List<double>.from(_fullRecordedAmplitudes);
      while (res.length < targetBarCount) {
        res.add(0.15);
      }
      return res;
    }

    final step = _fullRecordedAmplitudes.length / targetBarCount;
    final res = <double>[];
    for (var i = 0; i < targetBarCount; i++) {
      final start = (i * step).floor();
      final end = ((i + 1) * step).floor().clamp(
        start + 1,
        _fullRecordedAmplitudes.length,
      );
      var maxVal = 0.15;
      for (var j = start; j < end; j++) {
        if (_fullRecordedAmplitudes[j] > maxVal) {
          maxVal = _fullRecordedAmplitudes[j];
        }
      }
      res.add(maxVal);
    }
    return res;
  }

  Future<void> _handlePauseAndPreview() async {
    _timer?.cancel();
    _amplitudeTimer?.cancel();
    _amplitudeSub?.cancel();

    final result = await _recordingService.stopRecording(
      keepFile: true,
      waveform: _getResampledWaveform(28),
    );

    if (result != null && result.bytes.isNotEmpty) {
      setState(() {
        _recordingResult = result;
        _isPreviewMode = true;
        _duration = Duration(seconds: result.durationSeconds);
      });
    } else {
      widget.onCancel();
    }
  }

  Future<void> _handleContinueRecording() async {
    await _audioPlayer.stop();
    setState(() {
      _isPlaying = false;
      _isPreviewMode = false;
    });

    try {
      await _recordingService.startRecording();
      _startTimers();
    } catch (_) {}
  }

  Future<void> _togglePlayPause() async {
    if (_recordingResult == null) return;
    if (_isPlaying) {
      await _audioPlayer.pause();
    } else {
      if (_position >= _duration && _duration > Duration.zero) {
        await _audioPlayer.seek(Duration.zero);
      }
      await _audioPlayer.setPlaybackRate(_speed);
      final source = (_recordingResult?.bytes.isNotEmpty ?? false)
          ? BytesSource(_recordingResult!.bytes)
          : (kIsWeb
                ? UrlSource(_recordingResult!.path)
                : DeviceFileSource(_recordingResult!.path));
      await _audioPlayer.play(source);
    }
  }

  Future<void> _toggleSpeed() async {
    final nextSpeed = _speed == 1.0 ? 1.5 : (_speed == 1.5 ? 2.0 : 1.0);
    setState(() => _speed = nextSpeed);
    if (_isPlaying) {
      await _audioPlayer.setPlaybackRate(_speed);
    }
  }

  void _seekToRatio(double ratio) {
    if (_duration <= Duration.zero) return;
    final targetMs = (_duration.inMilliseconds * ratio.clamp(0.0, 1.0)).toInt();
    _audioPlayer.seek(Duration(milliseconds: targetMs));
  }

  Future<void> _handleCancel() async {
    _timer?.cancel();
    _amplitudeTimer?.cancel();
    _amplitudeSub?.cancel();
    await _audioPlayer.stop();
    await _recordingService.cancelRecording();
    widget.onCancel();
  }

  Future<void> _handleSend() async {
    _amplitudeTimer?.cancel();
    if (_isPreviewMode && _recordingResult != null) {
      await _audioPlayer.stop();
      widget.onRecordingComplete(
        VoiceRecordingResult(
          bytes: _recordingResult!.bytes,
          path: _recordingResult!.path,
          durationSeconds: _recordingResult!.durationSeconds,
          waveform: _recordingResult!.waveform,
          isViewOnce: _isViewOnce,
          ephemeralSeconds: _ephemeralSeconds,
        ),
      );
    } else {
      _timer?.cancel();
      _amplitudeSub?.cancel();
      final result = await _recordingService.stopRecording(
        keepFile: false,
        waveform: _getResampledWaveform(28),
      );
      if (result != null && result.bytes.isNotEmpty) {
        widget.onRecordingComplete(
          VoiceRecordingResult(
            bytes: result.bytes,
            path: result.path,
            durationSeconds: result.durationSeconds,
            waveform: result.waveform,
            isViewOnce: _isViewOnce,
            ephemeralSeconds: _ephemeralSeconds,
          ),
        );
      } else {
        widget.onCancel();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    if (_errorMessage != null) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: ext.errorBg,
            borderRadius: AppRadius.pillRadius,
            border: Border.all(color: ext.errorText.withValues(alpha: 0.4)),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isTight =
                  constraints.hasBoundedWidth && constraints.maxWidth < 280;
              final actionButton = SleraButton.ghost(
                size: SleraButtonSize.small,
                foregroundColor: ext.primaryText,
                label: _isPermanentlyDenied ? t.openSettings : t.grantPermission,
                onPressed: () async {
                  if (_isPermanentlyDenied && !kIsWeb) {
                    await openAppSettings();
                  } else {
                    setState(() {
                      _errorMessage = null;
                      _isInitializing = true;
                    });
                    _initAndStartRecording();
                  }
                },
              );
              final closeButton = SleraIconButton.ghost(
                size: SleraIconButtonSize.small,
                appIcon: AppIcons.close,
                onPressed: widget.onCancel,
              );

              if (isTight) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        AppIcon(
                          AppIcons.error,
                          color: ext.errorText,
                          size: AppIconSize.control,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.footnote.copyWith(
                              color: ext.errorText,
                            ),
                          ),
                        ),
                        closeButton,
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: actionButton,
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  AppIcon(
                    AppIcons.error,
                    color: ext.errorText,
                    size: AppIconSize.control,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.footnote.copyWith(
                        color: ext.errorText,
                      ),
                    ),
                  ),
                  actionButton,
                  closeButton,
                ],
              );
            },
          ),
        ),
      );
    }

    if (_isInitializing) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: const BoxDecoration(
            color: AppColors.transparent,
            borderRadius: AppRadius.pillRadius,
          ),
          child: Row(
            children: [
              const AppleSmallLoadingIndicator(),
              const SizedBox(width: AppSpacing.md),
              Flexible(
                child: Text(
                  t.startingRecording,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.footnote.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // ─────────────────────────────────────────────────────────────
    // 1. PAUSED / PREVIEW MODE (Playback, resume recording, ephemeral)
    // ─────────────────────────────────────────────────────────────
    if (_isPreviewMode) {
      final totalMs = _duration.inMilliseconds > 0
          ? _duration.inMilliseconds
          : ((_recordingResult?.durationSeconds ?? 1) * 1000);
      final currentRatio =
          (totalMs > 0 ? (_position.inMilliseconds / totalMs) : 0.0).clamp(
            0.0,
            1.0,
          );
      final waveform = _recordingResult?.waveform ?? _getResampledWaveform(28);

      return LayoutBuilder(
        builder: (context, outerConstraints) {
          final isTight =
              outerConstraints.hasBoundedWidth &&
              outerConstraints.maxWidth < 260;
          final horizPad = isTight ? AppSpacing.xs : AppSpacing.sm;
          final gap = isTight ? AppSpacing.xxs : AppSpacing.xs;

          return Container(
            height: 52,
            padding: EdgeInsets.symmetric(horizontal: horizPad),
            child: Row(
              children: [
                // Play / Pause Button
                SleraIconButton.ghost(
                  size: SleraIconButtonSize.small,
                  appIcon: _isPlaying ? AppIcons.pause : AppIcons.play,
                  selected: true,
                  iconColor: ext.primaryText,
                  onPressed: _togglePlayPause,
                ),

                // Waveform scrubber
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final availWidth =
                          constraints.hasBoundedWidth &&
                              constraints.maxWidth > 0
                          ? constraints.maxWidth
                          : 0.0;
                      final tapWidth = availWidth > 0 ? availWidth : 1.0;
                      final barWidth = availWidth < 80 ? 2.2 : 2.8;
                      final maxBars = availWidth <= 4
                          ? 0
                          : math.max(
                              1,
                              (availWidth / (barWidth + 2.0)).floor(),
                            );
                      final visibleCount = math.min(waveform.length, maxBars);

                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragUpdate: (details) {
                          _seekToRatio(details.localPosition.dx / tapWidth);
                        },
                        onTapDown: (details) {
                          _seekToRatio(details.localPosition.dx / tapWidth);
                        },
                        child: SizedBox(
                          height: 32,
                          child: visibleCount <= 0
                              ? const SizedBox.shrink()
                              : ClipRect(
                                  child: Row(
                                    mainAxisAlignment: visibleCount == 1
                                        ? MainAxisAlignment.center
                                        : MainAxisAlignment.spaceBetween,
                                    children: List.generate(visibleCount, (
                                      index,
                                    ) {
                                      final srcIndex = visibleCount == 1
                                          ? 0
                                          : (index *
                                                    (waveform.length - 1) /
                                                    (visibleCount - 1))
                                                .round()
                                                .clamp(0, waveform.length - 1);
                                      final amp = waveform[srcIndex];
                                      final barHeight = 4.0 + 22.0 * amp;
                                      final barRatio = index / visibleCount;
                                      final isFilled = barRatio <= currentRatio;

                                      return Container(
                                        width: barWidth,
                                        height: barHeight,
                                        decoration: BoxDecoration(
                                          color: isFilled
                                              ? ext.primaryText
                                              : ext.textPrimary.withValues(
                                                  alpha: 0.22,
                                                ),
                                          borderRadius: AppRadius.pillRadius,
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(width: isTight ? AppSpacing.xxs : AppSpacing.xs6),

                // Continue Recording Button
                SleraIconButton.ghost(
                  size: SleraIconButtonSize.small,
                  appIcon: AppIcons.mic,
                  selected: true,
                  iconColor: ext.primaryText,
                  tooltip: t.continueRecordingTooltip,
                  onPressed: _handleContinueRecording,
                ),

                // Playback speed
                GestureDetector(
                  onTap: _toggleSpeed,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isTight ? AppSpacing.xs : AppSpacing.xs6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: ext.surfaceAltColor,
                      borderRadius: AppRadius.smRadius,
                    ),
                    child: Text(
                      '${_speed}x',
                      style: AppTypography.caption2Emphasized
                          .copyWith(color: ext.textPrimary)
                          .tabularFigures(),
                    ),
                  ),
                ),
                SizedBox(width: gap),

                ..._buildDiscardAndSendButtons(ext, t),
              ],
            ),
          );
        },
      );
    }

    // ─────────────────────────────────────────────────────────────
    // 2. ACTIVE RECORDING MODE (Live waveform, pulsing red dot, Pause & Continue)
    // ─────────────────────────────────────────────────────────────
    return LayoutBuilder(
      builder: (context, outerConstraints) {
        final isTight =
            outerConstraints.hasBoundedWidth && outerConstraints.maxWidth < 280;
        final horizPad = isTight ? AppSpacing.sm : AppSpacing.base;
        final dotGap = isTight ? AppSpacing.xs : AppSpacing.sm;
        final timerGap = isTight ? AppSpacing.sm : AppSpacing.base;

        return Container(
          height: 52,
          padding: EdgeInsets.symmetric(horizontal: horizPad),
          child: Row(
            children: [
              // Pulsating Recording Red Dot
              AnimatedBuilder(
                animation: _pulseAnimController,
                builder: (context, child) {
                  return Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(
                        alpha: 0.3 + 0.7 * _pulseAnimController.value,
                      ),
                      shape: BoxShape.circle,
                    ),
                  );
                },
              ),
              SizedBox(width: dotGap),

              // Duration Timer
              ValueListenableBuilder<int>(
                valueListenable: _secondsNotifier,
                builder: (context, seconds, _) => Text(
                  _formatDuration(seconds),
                  style: AppTypography.subheadlineEmphasized
                      .copyWith(color: ext.textPrimary)
                      .tabularFigures(),
                ),
              ),
              SizedBox(width: timerGap),

              // Live Amplitude Soundwave Visualizer Bars
              Expanded(
                child: LayoutBuilder(
                  builder: (context, waveConstraints) {
                    final availWidth =
                        waveConstraints.hasBoundedWidth &&
                            waveConstraints.maxWidth > 0
                        ? waveConstraints.maxWidth
                        : 0.0;
                    return ValueListenableBuilder<List<double>>(
                      valueListenable: _liveAmplitudesNotifier,
                      builder: (context, amplitudes, _) {
                        const double barWidth = 3.0;
                        const double barMargin = 1.5;
                        const double slotWidth = barWidth + (barMargin * 2);
                        final int maxBars = (availWidth / slotWidth)
                            .floor()
                            .clamp(0, amplitudes.length);
                        if (maxBars == 0) {
                          return const SizedBox.shrink();
                        }
                        final visibleAmps = maxBars >= amplitudes.length
                            ? amplitudes
                            : amplitudes.sublist(amplitudes.length - maxBars);
                        return ClipRect(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: visibleAmps.map((amp) {
                              final barHeight = 4.0 + 20.0 * amp;
                              return Container(
                                width: barWidth,
                                height: barHeight,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: barMargin,
                                ),
                                decoration: BoxDecoration(
                                  color: ext.primaryText.withValues(
                                    alpha: (0.4 + 0.6 * amp).clamp(0.4, 1.0),
                                  ),
                                  borderRadius: AppRadius.pillRadius,
                                ),
                              );
                            }).toList(),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              // Pause & Preview button
              SleraIconButton.ghost(
                size: SleraIconButtonSize.small,
                appIcon: AppIcons.pause,
                selected: true,
                iconColor: ext.primaryText,
                tooltip: t.pauseAndPreviewTooltip,
                onPressed: _handlePauseAndPreview,
              ),

              ..._buildDiscardAndSendButtons(ext, t),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildDiscardAndSendButtons(
    AppThemeExtension ext,
    AppLocalizations t,
  ) {
    return [
      SleraIconButton.ghost(
        size: SleraIconButtonSize.small,
        appIcon: AppIcons.delete,
        iconColor: ext.errorText,
        tooltip: t.discardRecording,
        onPressed: _handleCancel,
      ),
      SleraIconButton.filled(
        size: SleraIconButtonSize.small,
        appIcon: AppIcons.arrowUp,
        color: AppColors.primary,
        iconColor: AppColors.textOnPrimary,
        tooltip: t.sendVoiceNote,
        onPressed: _handleSend,
      ),
    ];
  }
}

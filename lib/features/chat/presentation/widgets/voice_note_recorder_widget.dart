import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/media/voice_recording_service.dart';
import 'ephemeral_media_picker_sheet.dart';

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

  int _seconds = 0;
  bool _isInitializing = true;
  String? _errorMessage;
  bool _isPermanentlyDenied = false;

  // Active waveform amplitudes (sliding window of 16 normalized floats)
  final List<double> _liveAmplitudes = List.filled(16, 0.2, growable: true);
  final List<double> _fullRecordedAmplitudes = [];

  // Preview Mode State
  bool _isPreviewMode = false;
  VoiceRecordingResult? _recordingResult;

  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _speed = 1.0;

  // Ephemeral settings
  bool _isViewOnce = false;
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
        setState(() => _seconds++);
      }
    });

    _amplitudeSub?.cancel();
    _amplitudeSub = _recordingService
        .onAmplitudeChanged(const Duration(milliseconds: 80))
        .listen((amp) {
          _updateAmplitude(amp.current);
        });

    _amplitudeTimer?.cancel();
    _amplitudeTimer = Timer.periodic(const Duration(milliseconds: 75), (
      _,
    ) async {
      if (!mounted || _isPreviewMode) return;
      final amp = await _recordingService.getAmplitude();
      _updateAmplitude(amp.current);
    });
  }

  void _updateAmplitude(double db) {
    if (!mounted || _isPreviewMode) return;
    final norm = _normalizeAmplitude(db);
    setState(() {
      _liveAmplitudes.removeAt(0);
      _liveAmplitudes.add(norm);
      _fullRecordedAmplitudes.add(norm);
    });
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_errorMessage != null) {
      return Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.errorSurfaceDark : AppColors.errorSurface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            const Icon(
              CupertinoIcons.exclamationmark_circle,
              color: AppColors.error,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _errorMessage!,
                style: TextStyle(
                  color: isDark ? AppColors.primaryLight : AppColors.error,
                  fontSize: 13,
                ),
              ),
            ),
            TextButton(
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
              child: Text(
                _isPermanentlyDenied ? t.openSettings : t.grantPermission,
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(CupertinoIcons.clear, size: 18),
              onPressed: widget.onCancel,
            ),
          ],
        ),
      );
    }

    if (_isInitializing) {
      return Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.transparent,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Row(
          children: [
            const CupertinoActivityIndicator(radius: 10),
            const SizedBox(width: 12),
            Text(t.startingRecording, style: const TextStyle(fontSize: 13)),
          ],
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

      return Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            // Play / Pause Button
            IconButton(
              icon: Icon(
                _isPlaying
                    ? CupertinoIcons.pause_circle_fill
                    : CupertinoIcons.play_circle_fill,
                color: theme.colorScheme.primary,
                size: 28,
              ),
              onPressed: _togglePlayPause,
            ),

            // Waveform scrubber
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (details) {
                  final box = context.findRenderObject() as RenderBox?;
                  if (box != null) {
                    final localPos = details.localPosition.dx;
                    _seekToRatio(localPos / 140);
                  }
                },
                onTapDown: (details) {
                  final localPos = details.localPosition.dx;
                  _seekToRatio(localPos / 140);
                },
                child: SizedBox(
                  height: 32,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(waveform.length, (index) {
                      final amp = waveform[index];
                      final barHeight = 4.0 + 22.0 * amp;
                      final barRatio = index / waveform.length;
                      final isFilled = barRatio <= currentRatio;

                      return Container(
                        width: 2.8,
                        height: barHeight,
                        decoration: BoxDecoration(
                          color: isFilled
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface.withValues(
                                  alpha: 0.25,
                                ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),

            // Continue Recording Button
            IconButton(
              icon: Icon(
                CupertinoIcons.mic_fill,
                color: theme.colorScheme.primary,
                size: 20,
              ),
              tooltip: t.continueRecordingTooltip,
              onPressed: _handleContinueRecording,
            ),

            // Playback speed
            GestureDetector(
              onTap: _toggleSpeed,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.dividerDark
                      : AppColors.dividerLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${_speed}x',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),

            // Ephemeral Toggle Button
            EphemeralMediaButton(
              isViewOnce: _isViewOnce,
              ephemeralSeconds: _ephemeralSeconds,
              onTap: () {
                EphemeralMediaPickerSheet.show(
                  context,
                  isViewOnce: _isViewOnce,
                  ephemeralSeconds: _ephemeralSeconds,
                  onSelected: (viewOnce, seconds) {
                    setState(() {
                      _isViewOnce = viewOnce;
                      _ephemeralSeconds = seconds;
                    });
                  },
                );
              },
            ),

            // Discard Recording
            IconButton(
              icon: const Icon(
                CupertinoIcons.trash,
                color: AppColors.error,
                size: 20,
              ),
              tooltip: t.discardRecording,
              onPressed: _handleCancel,
            ),

            // Send Recording
            IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  CupertinoIcons.arrow_up,
                  color: AppColors.textOnPrimary,
                  size: 16,
                ),
              ),
              tooltip: t.sendVoiceNote,
              onPressed: _handleSend,
            ),
          ],
        ),
      );
    }

    // ─────────────────────────────────────────────────────────────
    // 2. ACTIVE RECORDING MODE (Live waveform, pulsing red dot, Pause & Continue)
    // ─────────────────────────────────────────────────────────────
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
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
          const SizedBox(width: 8),

          // Duration Timer
          Text(
            _formatDuration(_seconds),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: 'Courier',
            ),
          ),
          const SizedBox(width: 12),

          // Live Amplitude Soundwave Visualizer Bars
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: _liveAmplitudes.map((amp) {
                final barHeight = 4.0 + 20.0 * amp;
                return Container(
                  width: 3,
                  height: barHeight,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(
                      alpha: (0.4 + 0.6 * amp).clamp(0.4, 1.0),
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              }).toList(),
            ),
          ),

          // Pause & Preview button
          IconButton(
            icon: const Icon(
              CupertinoIcons.pause_fill,
              color: AppColors.primary,
              size: 20,
            ),
            tooltip: t.pauseAndPreviewTooltip,
            onPressed: _handlePauseAndPreview,
          ),

          // Delete / Cancel Button
          IconButton(
            icon: const Icon(
              CupertinoIcons.trash,
              color: AppColors.error,
              size: 20,
            ),
            tooltip: t.discardRecording,
            onPressed: _handleCancel,
          ),

          // Direct Send Recording Button
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.arrow_up,
                color: AppColors.textOnPrimary,
                size: 16,
              ),
            ),
            tooltip: t.sendVoiceNote,
            onPressed: _handleSend,
          ),
        ],
      ),
    );
  }
}

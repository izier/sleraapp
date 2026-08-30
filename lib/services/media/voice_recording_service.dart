import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

class VoiceRecordingResult {
  const VoiceRecordingResult({
    required this.bytes,
    required this.path,
    required this.durationSeconds,
    this.waveform = const [],
    this.isViewOnce = false,
    this.ephemeralSeconds,
  });

  final Uint8List bytes;
  final String path;
  final int durationSeconds;
  final List<double> waveform;
  final bool isViewOnce;
  final int? ephemeralSeconds;
}

class VoiceRecordingService {
  VoiceRecordingService({AudioRecorder? recorder})
      : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;
  String? _currentRecordingPath;
  DateTime? _recordingStartTime;

  Future<bool> hasPermission() async {
    try {
      return await _recorder.hasPermission();
    } catch (e) {
      debugPrint('[VoiceRecordingService] hasPermission error: $e');
      return false;
    }
  }

  Stream<Amplitude> onAmplitudeChanged(Duration interval) {
    return _recorder.onAmplitudeChanged(interval);
  }

  Future<Amplitude> getAmplitude() async {
    try {
      return await _recorder.getAmplitude();
    } catch (_) {
      return Amplitude(current: -50.0, max: -50.0);
    }
  }

  Future<bool> isRecording() async {
    return await _recorder.isRecording();
  }

  Future<bool> isPaused() async {
    try {
      return await _recorder.isPaused();
    } catch (_) {
      return false;
    }
  }

  Future<void> pauseRecording() async {
    try {
      if (await _recorder.isRecording()) {
        await _recorder.pause();
      }
    } catch (e) {
      debugPrint('[VoiceRecordingService] pauseRecording error: $e');
    }
  }

  Future<void> resumeRecording() async {
    try {
      if (await _recorder.isPaused()) {
        await _recorder.resume();
      }
    } catch (e) {
      debugPrint('[VoiceRecordingService] resumeRecording error: $e');
    }
  }

  Future<String?> startRecording() async {
    final hasPerm = await hasPermission();
    if (!hasPerm) {
      throw Exception('Microphone permission not granted');
    }

    final tempDir = await getTemporaryDirectory();
    final fileName = 'voice_${const Uuid().v4()}.m4a';
    final filePath = '${tempDir.path}${Platform.pathSeparator}$fileName';
    _currentRecordingPath = filePath;
    _recordingStartTime = DateTime.now();

    const config = RecordConfig(
      encoder: AudioEncoder.aacLc,
      bitRate: 128000,
      sampleRate: 44100,
    );

    await _recorder.start(config, path: filePath);
    return filePath;
  }

  Future<VoiceRecordingResult?> stopRecording({
    bool keepFile = true,
    List<double> waveform = const [],
  }) async {
    try {
      final isRec = await _recorder.isRecording();
      if (!isRec) return null;

      final path = await _recorder.stop();
      final targetPath = path ?? _currentRecordingPath;
      if (targetPath == null) return null;

      final file = File(targetPath);
      if (!await file.exists()) return null;

      final bytes = await file.readAsBytes();
      final duration = _recordingStartTime != null
          ? DateTime.now().difference(_recordingStartTime!).inSeconds
          : 1;

      if (!keepFile) {
        try {
          await file.delete();
        } catch (_) {}
      }

      _currentRecordingPath = null;
      _recordingStartTime = null;

      return VoiceRecordingResult(
        bytes: bytes,
        path: targetPath,
        durationSeconds: duration < 1 ? 1 : duration,
        waveform: waveform,
      );
    } catch (e) {
      debugPrint('[VoiceRecordingService] stopRecording error: $e');
      return null;
    }
  }

  Future<void> cancelRecording() async {
    try {
      if (await _recorder.isRecording()) {
        final path = await _recorder.stop();
        if (path != null) {
          final file = File(path);
          if (await file.exists()) {
            await file.delete();
          }
        }
      }
      if (_currentRecordingPath != null) {
        final file = File(_currentRecordingPath!);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (e) {
      debugPrint('[VoiceRecordingService] cancelRecording error: $e');
    } finally {
      _currentRecordingPath = null;
      _recordingStartTime = null;
    }
  }

  void dispose() {
    _recorder.dispose();
  }
}

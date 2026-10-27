import 'dart:async';
import 'dart:convert';
import 'dart:io' show File;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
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
      if (!kIsWeb) {
        final status = await Permission.microphone.status;
        if (!status.isGranted) {
          final result = await Permission.microphone.request();
          if (!result.isGranted) {
            return false;
          }
        }
      }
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

    String filePath = '';
    if (!kIsWeb) {
      final tempDir = await getTemporaryDirectory();
      final fileName = 'voice_${const Uuid().v4()}.m4a';
      filePath = '${tempDir.path}/$fileName';
    }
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

      Uint8List bytes;
      if (kIsWeb) {
        if (targetPath.startsWith('blob:') || targetPath.startsWith('http')) {
          final response = await Dio().get<List<int>>(
            targetPath,
            options: Options(responseType: ResponseType.bytes),
          );
          bytes = Uint8List.fromList(response.data!);
        } else if (targetPath.startsWith('data:')) {
          final commaIndex = targetPath.indexOf(',');
          final base64Str = commaIndex != -1
              ? targetPath.substring(commaIndex + 1)
              : targetPath;
          bytes = base64Decode(base64Str);
        } else {
          bytes = Uint8List(0);
        }
      } else {
        final file = File(targetPath);
        if (!await file.exists()) return null;

        bytes = await file.readAsBytes();

        if (!keepFile) {
          try {
            await file.delete();
          } catch (_) {}
        }
      }

      final duration = _recordingStartTime != null
          ? DateTime.now().difference(_recordingStartTime!).inSeconds
          : 1;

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
        if (!kIsWeb && path != null) {
          final file = File(path);
          if (await file.exists()) {
            await file.delete();
          }
        }
      }
      if (!kIsWeb &&
          _currentRecordingPath != null &&
          _currentRecordingPath!.isNotEmpty) {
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

  void deleteFile(String? path) {
    if (!kIsWeb && path != null && path.isNotEmpty) {
      try {
        final file = File(path);
        if (file.existsSync()) {
          file.deleteSync();
        }
      } catch (_) {}
    }
  }

  void dispose() {
    _recorder.dispose();
  }
}

import 'dart:async';

import 'package:web/web.dart' as web;

import 'slera_sound.dart';

/// In-memory Web Audio API tone synthesizer for Slera Web SFX.
///
/// Generates subtle short tones locally instead of requesting `.wav` URLs over
/// HTTP, preventing download managers (such as IDM) from intercepting SFX
/// assets as downloadable media files.
class WebSfxPlayer {
  web.AudioContext? _ctx;
  Timer? _loopTimer;

  web.AudioContext? _ensureContext() {
    try {
      final ctx = _ctx ??= web.AudioContext();
      if (ctx.state == 'suspended') {
        ctx.resume();
      }
      return ctx;
    } catch (_) {
      return null;
    }
  }

  Future<void> play(SleraSound sound, {double volume = 0.45}) async {
    final gain = (volume.clamp(0.0, 1.0)) * 0.22;
    if (gain <= 0) return;

    switch (sound) {
      case SleraSound.actionPop:
        _playTone(freqHz: 620, durationMs: 55, gain: gain, endFreqHz: 780);
      case SleraSound.leftoverCleared:
      case SleraSound.inventoryTransfer:
        _playChime(const [523.25, 659.25], stepMs: 55, gain: gain);
      case SleraSound.timerPreAlert:
        _playChime(const [880, 880], stepMs: 110, gain: gain);
      case SleraSound.cookingCompleted:
      case SleraSound.aiMagicRecipe:
      case SleraSound.marketRadarDeal:
        _playChime(const [587.33, 783.99, 987.77], stepMs: 70, gain: gain);
      case SleraSound.voiceMicStart:
        _playTone(freqHz: 520, durationMs: 70, gain: gain, endFreqHz: 740);
      case SleraSound.voiceMicStop:
        _playTone(freqHz: 680, durationMs: 70, gain: gain, endFreqHz: 460);
      case SleraSound.callConnected:
        _playChime(const [523.25, 783.99], stepMs: 80, gain: gain);
      case SleraSound.callEnded:
        _playTone(freqHz: 440, durationMs: 110, gain: gain, endFreqHz: 330);
      case SleraSound.messageSent:
        _playTone(freqHz: 660, durationMs: 50, gain: gain * 0.85);
      case SleraSound.messageReceived:
        _playTone(freqHz: 540, durationMs: 65, gain: gain * 0.85, endFreqHz: 660);
      case SleraSound.socialLikeBookmark:
        _playTone(freqHz: 720, durationMs: 55, gain: gain, endFreqHz: 920);
      case SleraSound.brandSonicLogo:
        _playChime(const [523.25, 659.25, 783.99], stepMs: 80, gain: gain);
      case SleraSound.timerAlarm:
        _playChime(const [880, 1046.5], stepMs: 120, gain: gain);
      case SleraSound.callIncoming:
        _playChime(const [659.25, 783.99], stepMs: 140, gain: gain);
      case SleraSound.callOutgoing:
        _playTone(freqHz: 440, durationMs: 260, gain: gain * 0.7);
    }
  }

  Future<void> playStep(int stepNumber, {double volume = 0.45}) async {
    final gain = (volume.clamp(0.0, 1.0)) * 0.22;
    if (gain <= 0) return;
    final clamped = stepNumber.clamp(1, 5);
    const scaleHz = [523.25, 587.33, 659.25, 783.99, 880.0];
    _playTone(
      freqHz: scaleHz[clamped - 1],
      durationMs: 60,
      gain: gain,
      endFreqHz: scaleHz[clamped - 1] * 1.12,
    );
  }

  Future<void> startLoop(SleraSound sound, {double volume = 0.7}) async {
    await stopLoop();
    unawaited(play(sound, volume: volume));
    final period = sound == SleraSound.callOutgoing
        ? const Duration(milliseconds: 1800)
        : const Duration(milliseconds: 1200);
    _loopTimer = Timer.periodic(period, (_) {
      unawaited(play(sound, volume: volume));
    });
  }

  Future<void> stopLoop() async {
    _loopTimer?.cancel();
    _loopTimer = null;
  }

  void _playChime(
    List<double> notesHz, {
    required int stepMs,
    required double gain,
  }) {
    for (var i = 0; i < notesHz.length; i++) {
      _playTone(
        freqHz: notesHz[i],
        durationMs: 90,
        gain: gain,
        delaySeconds: i * (stepMs / 1000.0),
      );
    }
  }

  void _playTone({
    required double freqHz,
    required int durationMs,
    required double gain,
    double? endFreqHz,
    double delaySeconds = 0,
  }) {
    final ctx = _ensureContext();
    if (ctx == null) return;

    try {
      final now = ctx.currentTime + delaySeconds;
      final duration = durationMs / 1000.0;

      final osc = ctx.createOscillator();
      final gainNode = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(freqHz, now);
      if (endFreqHz != null) {
        osc.frequency.exponentialRampToValueAtTime(endFreqHz, now + duration);
      }

      gainNode.gain.setValueAtTime(0.0001, now);
      gainNode.gain.exponentialRampToValueAtTime(
        gain.clamp(0.001, 0.3),
        now + 0.01,
      );
      gainNode.gain.exponentialRampToValueAtTime(0.0001, now + duration);

      osc.connect(gainNode);
      gainNode.connect(ctx.destination);
      osc.start(now);
      osc.stop(now + duration + 0.01);
    } catch (_) {
      // Browsers may block Web Audio before a user gesture; ignore gracefully.
    }
  }

  void dispose() {
    _loopTimer?.cancel();
    _loopTimer = null;
    try {
      _ctx?.close();
    } catch (_) {}
    _ctx = null;
  }
}


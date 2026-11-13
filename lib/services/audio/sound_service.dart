import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/app_settings_provider.dart';
import 'slera_sound.dart';
import 'web_sfx_player.dart';

export 'slera_sound.dart';

/// Core audio feedback service for Slera.
///
/// Handles single-shot micro SFX, sequential step ladders, and loopable alarms / ringtones
/// while honoring OS/device mute & sound-effect settings.
class SoundService {
  SoundService(
    this._ref, {
    @visibleForTesting Future<bool> Function({bool isAlarm})?
    deviceSoundAllowedChecker,
    @visibleForTesting Future<void> Function(String assetPath, double volume)?
    assetPlayerOverride,
  }) : _deviceSoundAllowedChecker = deviceSoundAllowedChecker,
       _assetPlayerOverride = assetPlayerOverride;

  static const double defaultSfxVolume = 0.45;
  static const MethodChannel _audioDeviceChannel = MethodChannel(
    'slera/audio_device',
  );

  static final AudioContext _sfxAudioContext = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.assistanceSonification,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
    ),
  );

  static final AudioContext _alarmAudioContext = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.alarm,
      audioFocus: AndroidAudioFocus.gainTransientMayDuck,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: const {AVAudioSessionOptions.mixWithOthers},
    ),
  );

  final Ref _ref;
  final Future<bool> Function({bool isAlarm})? _deviceSoundAllowedChecker;
  final Future<void> Function(String assetPath, double volume)?
  _assetPlayerOverride;

  AudioPlayer? _sfxPlayer;
  AudioPlayer? _loopPlayer;
  WebSfxPlayer? _webPlayer;
  SleraSound? _currentLoopingSound;

  AudioPlayer get _getSfxPlayer =>
      _sfxPlayer ??= AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  AudioPlayer get _getLoopPlayer =>
      _loopPlayer ??= AudioPlayer()..setReleaseMode(ReleaseMode.loop);
  WebSfxPlayer get _getWebPlayer => _webPlayer ??= WebSfxPlayer();

  Future<bool> _isDeviceSoundAllowed({bool isAlarm = false}) async {
    final override = _deviceSoundAllowedChecker;
    if (override != null) {
      return override(isAlarm: isAlarm);
    }

    if (kIsWeb) return true;

    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final method = isAlarm ? 'canPlayAlarm' : 'canPlaySoundEffects';
        final allowed = await _audioDeviceChannel.invokeMethod<bool>(method);
        return allowed ?? true;
      } catch (_) {
        // Channel unavailable in unit tests or unsupported embedders.
        return true;
      }
    }

    // On iOS, AVAudioSessionCategory.ambient automatically obeys the physical Mute switch.
    return true;
  }

  /// Triggers a one-shot sound effect, respecting user settings, device mute/SFX settings,
  /// and triggering paired haptics.
  Future<void> play(
    SleraSound sound, {
    SleraHaptic haptic = SleraHaptic.light,
    double volume = defaultSfxVolume,
  }) async {
    _triggerHaptic(haptic);

    try {
      final soundEnabled = _ref.read(soundEffectsEnabledProvider);
      if (!soundEnabled) return;

      final deviceAllowed = await _isDeviceSoundAllowed();
      if (!deviceAllowed) return;

      final safeVolume = volume.clamp(0.0, 1.0);
      if (kIsWeb && _assetPlayerOverride == null) {
        await _getWebPlayer.play(sound, volume: safeVolume);
        return;
      }

      if (_assetPlayerOverride != null) {
        await _assetPlayerOverride(sound.assetPath, safeVolume);
        return;
      }

      final player = _getSfxPlayer;
      await player.setAudioContext(_sfxAudioContext);
      await player.setVolume(safeVolume);
      await player.stop();
      await player.play(AssetSource(sound.assetPath));
    } catch (e) {
      debugPrint('[SoundService] play error for ${sound.fileName}: $e');
    }
  }

  /// Plays a pitch-ascended pop for sequential item checklists or cooking steps (1 to 5).
  Future<void> playStep(
    int stepNumber, {
    int maxSteps = 5,
    SleraHaptic haptic = SleraHaptic.selection,
    double volume = defaultSfxVolume,
  }) async {
    _triggerHaptic(haptic);

    try {
      final soundEnabled = _ref.read(soundEffectsEnabledProvider);
      if (!soundEnabled) return;

      final deviceAllowed = await _isDeviceSoundAllowed();
      if (!deviceAllowed) return;

      final clampedStep = stepNumber.clamp(1, maxSteps);
      final safeVolume = volume.clamp(0.0, 1.0);
      if (kIsWeb && _assetPlayerOverride == null) {
        await _getWebPlayer.playStep(clampedStep, volume: safeVolume);
        return;
      }

      final assetPath = 'sounds/sfx_action_pop_step$clampedStep.wav';
      if (_assetPlayerOverride != null) {
        await _assetPlayerOverride(assetPath, safeVolume);
        return;
      }

      final player = _getSfxPlayer;
      await player.setAudioContext(_sfxAudioContext);
      await player.setVolume(safeVolume);
      await player.stop();
      await player.play(AssetSource(assetPath));
    } catch (e) {
      // Fallback to primary action pop if step file is unavailable
      debugPrint('[SoundService] playStep fallback for step $stepNumber: $e');
      await play(SleraSound.actionPop, haptic: SleraHaptic.none, volume: volume);
    }
  }

  /// Starts playing a loopable sound (e.g. [SleraSound.timerAlarm], [SleraSound.callIncoming], [SleraSound.callOutgoing]).
  Future<void> startLoop(SleraSound sound, {double volume = 0.85}) async {
    try {
      final soundEnabled = _ref.read(soundEffectsEnabledProvider);
      if (!soundEnabled) return;

      final isAlarm = sound == SleraSound.timerAlarm;
      final deviceAllowed = await _isDeviceSoundAllowed(isAlarm: isAlarm);
      if (!deviceAllowed) return;

      if (_currentLoopingSound == sound) return;

      _currentLoopingSound = sound;
      final safeVolume = volume.clamp(0.0, 1.0);
      if (kIsWeb && _assetPlayerOverride == null) {
        await _getWebPlayer.startLoop(sound, volume: safeVolume);
        return;
      }

      if (_assetPlayerOverride != null) {
        await _assetPlayerOverride(sound.assetPath, safeVolume);
        return;
      }

      final player = _getLoopPlayer;
      await player.setAudioContext(
        isAlarm ? _alarmAudioContext : _sfxAudioContext,
      );
      await player.stop();
      await player.setVolume(safeVolume);
      await player.play(AssetSource(sound.assetPath));
    } catch (e) {
      debugPrint('[SoundService] startLoop error for ${sound.fileName}: $e');
    }
  }

  /// Stops any currently playing looping sound.
  Future<void> stopLoop() async {
    _currentLoopingSound = null;
    try {
      if (kIsWeb) {
        await _webPlayer?.stopLoop();
      }
      await _loopPlayer?.stop();
    } catch (e) {
      debugPrint('[SoundService] stopLoop error: $e');
    }
  }

  /// Configures speakerphone routing for calls (Speaker vs Earpiece).
  Future<void> setSpeakerphoneOn(bool enabled) async {
    if (kIsWeb) return;
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: AudioContextAndroid(
            isSpeakerphoneOn: enabled,
            stayAwake: true,
            contentType: AndroidContentType.speech,
            usageType: AndroidUsageType.voiceCommunication,
            audioFocus: AndroidAudioFocus.gainTransient,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playAndRecord,
            options: enabled
                ? const {
                    AVAudioSessionOptions.defaultToSpeaker,
                    AVAudioSessionOptions.allowBluetooth,
                  }
                : const {AVAudioSessionOptions.allowBluetooth},
          ),
        ),
      );
    } catch (e) {
      debugPrint('[SoundService] setSpeakerphoneOn error: $e');
    }
  }

  /// Triggers device haptic feedback.
  void _triggerHaptic(SleraHaptic haptic) {
    try {
      final hapticsEnabled = _ref.read(hapticsEnabledProvider);
      if (!hapticsEnabled || haptic == SleraHaptic.none) return;

      switch (haptic) {
        case SleraHaptic.selection:
          unawaited(HapticFeedback.selectionClick());
        case SleraHaptic.light:
          unawaited(HapticFeedback.lightImpact());
        case SleraHaptic.medium:
          unawaited(HapticFeedback.mediumImpact());
        case SleraHaptic.heavy:
          unawaited(HapticFeedback.heavyImpact());
        case SleraHaptic.none:
          break;
      }
    } catch (e) {
      debugPrint('[SoundService] _triggerHaptic error: $e');
    }
  }

  /// Releases resources.
  void dispose() {
    _sfxPlayer?.dispose();
    _loopPlayer?.dispose();
    _webPlayer?.dispose();
  }
}

/// Provider for the [SoundService] instance.
final soundServiceProvider = Provider<SoundService>((ref) {
  final service = SoundService(ref);
  ref.onDispose(service.dispose);
  return service;
});

/// Convenience provider for whether sound effects are enabled in user settings.
final soundEffectsEnabledProvider = Provider<bool>((ref) {
  return ref.watch(appSettingsProvider.select((s) => s.soundEffectsEnabled));
});

/// Convenience provider for whether haptic feedback is enabled in user settings.
final hapticsEnabledProvider = Provider<bool>((ref) {
  return ref.watch(appSettingsProvider.select((s) => s.hapticsEnabled));
});

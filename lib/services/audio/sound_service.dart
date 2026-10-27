import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/app_settings_provider.dart';

/// Available sounds across Slera with their asset paths.
enum SleraSound {
  // Inventory & Shopping (Category A)
  actionPop('sfx_action_pop.wav'),
  leftoverCleared('sfx_leftover_cleared.wav'),
  inventoryTransfer('sfx_inventory_transfer.wav'),

  // Cooking Mode & Alarms (Category B)
  timerAlarm('sfx_timer_alarm.wav', isLoopable: true),
  timerPreAlert('sfx_timer_pre_alert.wav'),
  cookingCompleted('sfx_cooking_completed.wav'),

  // AI & Intelligence (Category C)
  aiMagicRecipe('sfx_ai_magic_recipe.wav'),
  voiceMicStart('sfx_voice_mic_start.wav'),
  voiceMicStop('sfx_voice_mic_stop.wav'),
  marketRadarDeal('sfx_market_radar_deal.wav'),

  // Calling & Video (Category D)
  callIncoming('sfx_call_ringtone_incoming.wav', isLoopable: true),
  callOutgoing('sfx_call_ringback_outgoing.wav', isLoopable: true),
  callConnected('sfx_call_connected.wav'),
  callEnded('sfx_call_ended.wav'),

  // Chat & Social (Category E)
  messageSent('sfx_message_sent.wav'),
  messageReceived('sfx_message_received.wav'),
  socialLikeBookmark('sfx_social_like_bookmark.wav'),

  // Brand Sonic Identity (Category F)
  brandSonicLogo('sfx_brand_sonic_logo.wav');

  const SleraSound(this.fileName, {this.isLoopable = false});

  final String fileName;
  final bool isLoopable;

  String get assetPath => 'sounds/$fileName';
}

/// Types of haptic vibration paired with audio cues.
enum SleraHaptic { selection, light, medium, heavy, none }

/// Core audio feedback service for Slera.
///
/// Handles single-shot micro SFX, sequential step ladders, and loopable alarms / ringtones.
class SoundService {
  SoundService(this._ref);

  final Ref _ref;
  AudioPlayer? _sfxPlayer;
  AudioPlayer? _loopPlayer;
  SleraSound? _currentLoopingSound;

  AudioPlayer get _getSfxPlayer =>
      _sfxPlayer ??= AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  AudioPlayer get _getLoopPlayer =>
      _loopPlayer ??= AudioPlayer()..setReleaseMode(ReleaseMode.loop);

  /// Triggers a one-shot sound effect, respecting user settings and triggering paired haptics.
  Future<void> play(
    SleraSound sound, {
    SleraHaptic haptic = SleraHaptic.light,
    double volume = 1.0,
  }) async {
    _triggerHaptic(haptic);

    try {
      final soundEnabled = _ref.read(soundEffectsEnabledProvider);
      if (!soundEnabled) return;

      final player = _getSfxPlayer;
      await player.setVolume(volume.clamp(0.0, 1.0));
      await player.stop();
      final playFuture = player.play(AssetSource(sound.assetPath));
      if (kIsWeb) {
        await playFuture.timeout(const Duration(seconds: 2));
      } else {
        await playFuture;
      }
    } catch (e) {
      if (kIsWeb && (e is TimeoutException || e.toString().contains('NotAllowedError'))) {
        // Expected when browser autoplay policy blocks sound before user interaction
        return;
      }
      debugPrint('[SoundService] play error for ${sound.fileName}: $e');
    }
  }

  /// Plays a pitch-ascended pop for sequential item checklists or cooking steps (1 to 5).
  Future<void> playStep(
    int stepNumber, {
    int maxSteps = 5,
    SleraHaptic haptic = SleraHaptic.selection,
  }) async {
    _triggerHaptic(haptic);

    try {
      final soundEnabled = _ref.read(soundEffectsEnabledProvider);
      if (!soundEnabled) return;

      final clampedStep = stepNumber.clamp(1, maxSteps);
      final assetPath = 'sounds/sfx_action_pop_step$clampedStep.wav';
      final player = _getSfxPlayer;
      await player.stop();
      await player.play(AssetSource(assetPath));
    } catch (e) {
      // Fallback to primary action pop if step file is unavailable
      debugPrint('[SoundService] playStep fallback for step $stepNumber: $e');
      await play(SleraSound.actionPop, haptic: SleraHaptic.none);
    }
  }

  /// Starts playing a loopable sound (e.g. [SleraSound.timerAlarm], [SleraSound.callIncoming], [SleraSound.callOutgoing]).
  Future<void> startLoop(SleraSound sound, {double volume = 1.0}) async {
    try {
      final soundEnabled = _ref.read(soundEffectsEnabledProvider);
      if (!soundEnabled) return;

      if (_currentLoopingSound == sound) return;

      _currentLoopingSound = sound;
      final player = _getLoopPlayer;
      await player.stop();
      await player.setVolume(volume.clamp(0.0, 1.0));
      await player.play(AssetSource(sound.assetPath));
    } catch (e) {
      debugPrint('[SoundService] startLoop error for ${sound.fileName}: $e');
    }
  }

  /// Stops any currently playing looping sound.
  Future<void> stopLoop() async {
    _currentLoopingSound = null;
    try {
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

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/services/audio/sound_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SoundService device settings gate', () {
    test('plays SFX at subtle default volume when user & device settings allow', () async {
      final played = <(String, double)>[];
      final container = ProviderContainer(
        overrides: [
          soundEffectsEnabledProvider.overrideWithValue(true),
          hapticsEnabledProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      final provider = Provider<SoundService>(
        (ref) => SoundService(
          ref,
          deviceSoundAllowedChecker: ({bool isAlarm = false}) async => true,
          assetPlayerOverride: (path, volume) async {
            played.add((path, volume));
          },
        ),
      );

      final service = container.read(provider);
      await service.play(SleraSound.actionPop, haptic: SleraHaptic.none);

      expect(played, [
        ('sounds/sfx_action_pop.wav', SoundService.defaultSfxVolume),
      ]);
    });

    test('suppresses SFX when device is muted or system sound effects are off', () async {
      final played = <(String, double)>[];
      final container = ProviderContainer(
        overrides: [
          soundEffectsEnabledProvider.overrideWithValue(true),
          hapticsEnabledProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      final provider = Provider<SoundService>(
        (ref) => SoundService(
          ref,
          deviceSoundAllowedChecker: ({bool isAlarm = false}) async => false,
          assetPlayerOverride: (path, volume) async {
            played.add((path, volume));
          },
        ),
      );

      final service = container.read(provider);
      await service.play(SleraSound.actionPop, haptic: SleraHaptic.none);
      await service.playStep(3, haptic: SleraHaptic.none);

      expect(played, isEmpty);
    });

    test('suppresses SFX when app setting is disabled even if device allows', () async {
      final played = <(String, double)>[];
      var checkedDevice = false;
      final container = ProviderContainer(
        overrides: [
          soundEffectsEnabledProvider.overrideWithValue(false),
          hapticsEnabledProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      final provider = Provider<SoundService>(
        (ref) => SoundService(
          ref,
          deviceSoundAllowedChecker: ({bool isAlarm = false}) async {
            checkedDevice = true;
            return true;
          },
          assetPlayerOverride: (path, volume) async {
            played.add((path, volume));
          },
        ),
      );

      final service = container.read(provider);
      await service.play(SleraSound.actionPop, haptic: SleraHaptic.none);

      expect(played, isEmpty);
      expect(checkedDevice, isFalse);
    });

    test('startLoop passes isAlarm flag cleanly for timerAlarm', () async {
      final calls = <bool>[];
      final played = <(String, double)>[];
      final container = ProviderContainer(
        overrides: [
          soundEffectsEnabledProvider.overrideWithValue(true),
          hapticsEnabledProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      final provider = Provider<SoundService>(
        (ref) => SoundService(
          ref,
          deviceSoundAllowedChecker: ({bool isAlarm = false}) async {
            calls.add(isAlarm);
            return true;
          },
          assetPlayerOverride: (path, volume) async {
            played.add((path, volume));
          },
        ),
      );

      final service = container.read(provider);
      await service.startLoop(SleraSound.timerAlarm);
      // Re-invoking the same active loop sound does not re-trigger playback.
      await service.startLoop(SleraSound.timerAlarm);

      expect(calls, [true, true]);
      expect(played.length, 1);
      expect(played.first.$1, 'sounds/sfx_timer_alarm.wav');
    });
  });
}


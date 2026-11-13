import 'slera_sound.dart';

/// No-op Web Audio synthesizer stub on non-web platforms.
class WebSfxPlayer {
  Future<void> play(SleraSound sound, {double volume = 0.45}) async {}

  Future<void> playStep(int stepNumber, {double volume = 0.45}) async {}

  Future<void> startLoop(SleraSound sound, {double volume = 0.7}) async {}

  Future<void> stopLoop() async {}

  void dispose() {}
}


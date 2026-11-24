import 'dart:io';

import 'package:slera/shared/providers/app_settings_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempDir = await Directory.systemTemp.createTemp('slera_settings_test_');
    Hive.init(tempDir.path);
    await Hive.openBox('settings');
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('loads default voice guide settings', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final settings = container.read(appSettingsProvider);

    expect(settings.themeMode, ThemeMode.system);
    expect(settings.locale, const Locale('en'));
    expect(settings.voiceGuideEnabled, isTrue);
    expect(settings.voiceAutoReadNextStep, isTrue);
    expect(settings.voiceConfirmActions, isTrue);
    expect(settings.voiceTimerAnnouncements, isTrue);
    expect(settings.voiceLanguageCode, 'app');
    expect(settings.voiceSpeechRate, 1.0);
    expect(settings.notifyRecommendations, isTrue);
    expect(settings.notifyPantryExpiry, isTrue);
    expect(settings.notifySocial, isTrue);
    expect(settings.notifyCookingTimers, isTrue);
  });

  test('persists voice guide settings and clamps speech rate', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(appSettingsProvider.notifier);

    await notifier.setVoiceGuideEnabled(false);
    await notifier.setVoiceAutoReadNextStep(false);
    await notifier.setVoiceConfirmActions(false);
    await notifier.setVoiceTimerAnnouncements(false);
    await notifier.setVoiceLanguageCode('id');
    await notifier.setVoiceSpeechRate(2.0);
    await notifier.setNotifyRecommendations(false);
    await notifier.setNotifyPantryExpiry(false);
    await notifier.setNotifySocial(false);
    await notifier.setNotifyCookingTimers(false);

    final saved = Hive.box('settings');
    expect(saved.get('voiceGuideEnabled'), isFalse);
    expect(saved.get('voiceAutoReadNextStep'), isFalse);
    expect(saved.get('voiceConfirmActions'), isFalse);
    expect(saved.get('voiceTimerAnnouncements'), isFalse);
    expect(saved.get('voiceLanguageCode'), 'id');
    expect(saved.get('voiceSpeechRate'), 1.4);
    expect(saved.get('notifyRecommendations'), isFalse);
    expect(saved.get('notifyPantryExpiry'), isFalse);
    expect(saved.get('notifySocial'), isFalse);
    expect(saved.get('notifyCookingTimers'), isFalse);

    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    final settings = restored.read(appSettingsProvider);

    expect(settings.voiceGuideEnabled, isFalse);
    expect(settings.voiceAutoReadNextStep, isFalse);
    expect(settings.voiceConfirmActions, isFalse);
    expect(settings.voiceTimerAnnouncements, isFalse);
    expect(settings.voiceLanguageCode, 'id');
    expect(settings.voiceSpeechRate, 1.4);
    expect(settings.notifyRecommendations, isFalse);
    expect(settings.notifyPantryExpiry, isFalse);
    expect(settings.notifySocial, isFalse);
    expect(settings.notifyCookingTimers, isFalse);
    expect(settings.measurementSystem, 'auto');
  });

  test('setMeasurementSystem persists normalized values and falls back on invalid', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(appSettingsProvider.notifier);
    await notifier.setMeasurementSystem('imperial');
    expect(container.read(measurementSystemProvider), 'imperial');

    await notifier.setMeasurementSystem('METRIC');
    expect(container.read(measurementSystemProvider), 'metric');

    await notifier.setMeasurementSystem('unknown');
    expect(container.read(measurementSystemProvider), 'auto');
  });
}

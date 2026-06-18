import 'dart:io';

import 'package:bumbu/shared/providers/app_settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempDir = await Directory.systemTemp.createTemp('bumbu_settings_test_');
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

    final saved = Hive.box('settings');
    expect(saved.get('voiceGuideEnabled'), isFalse);
    expect(saved.get('voiceAutoReadNextStep'), isFalse);
    expect(saved.get('voiceConfirmActions'), isFalse);
    expect(saved.get('voiceTimerAnnouncements'), isFalse);
    expect(saved.get('voiceLanguageCode'), 'id');
    expect(saved.get('voiceSpeechRate'), 1.4);

    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    final settings = restored.read(appSettingsProvider);

    expect(settings.voiceGuideEnabled, isFalse);
    expect(settings.voiceAutoReadNextStep, isFalse);
    expect(settings.voiceConfirmActions, isFalse);
    expect(settings.voiceTimerAnnouncements, isFalse);
    expect(settings.voiceLanguageCode, 'id');
    expect(settings.voiceSpeechRate, 1.4);
  });
}

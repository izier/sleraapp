import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../l10n/app_localizations.dart';

class AppSettingsState {
  const AppSettingsState({
    this.themeMode = ThemeMode.system,
    this.locale = const Locale('en'),
    this.voiceGuideEnabled = true,
    this.voiceAutoReadNextStep = true,
    this.voiceConfirmActions = true,
    this.voiceTimerAnnouncements = true,
    this.voiceLanguageCode = 'app',
    this.voiceSpeechRate = 1.0,
    this.notifyRecommendations = true,
    this.notifyPantryExpiry = true,
    this.notifySocial = true,
    this.notifyCookingTimers = true,
    this.soundEffectsEnabled = true,
    this.hapticsEnabled = true,
    this.measurementSystem = 'auto',
  });

  final ThemeMode themeMode;
  final Locale locale;
  final bool voiceGuideEnabled;
  final bool voiceAutoReadNextStep;
  final bool voiceConfirmActions;
  final bool voiceTimerAnnouncements;
  final String voiceLanguageCode;
  final double voiceSpeechRate;
  final bool notifyRecommendations;
  final bool notifyPantryExpiry;
  final bool notifySocial;
  final bool notifyCookingTimers;
  final bool soundEffectsEnabled;
  final bool hapticsEnabled;
  final String measurementSystem;

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    bool? voiceGuideEnabled,
    bool? voiceAutoReadNextStep,
    bool? voiceConfirmActions,
    bool? voiceTimerAnnouncements,
    String? voiceLanguageCode,
    double? voiceSpeechRate,
    bool? notifyRecommendations,
    bool? notifyPantryExpiry,
    bool? notifySocial,
    bool? notifyCookingTimers,
    bool? soundEffectsEnabled,
    bool? hapticsEnabled,
    String? measurementSystem,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      voiceGuideEnabled: voiceGuideEnabled ?? this.voiceGuideEnabled,
      voiceAutoReadNextStep:
          voiceAutoReadNextStep ?? this.voiceAutoReadNextStep,
      voiceConfirmActions: voiceConfirmActions ?? this.voiceConfirmActions,
      voiceTimerAnnouncements:
          voiceTimerAnnouncements ?? this.voiceTimerAnnouncements,
      voiceLanguageCode: voiceLanguageCode ?? this.voiceLanguageCode,
      voiceSpeechRate: voiceSpeechRate ?? this.voiceSpeechRate,
      notifyRecommendations:
          notifyRecommendations ?? this.notifyRecommendations,
      notifyPantryExpiry: notifyPantryExpiry ?? this.notifyPantryExpiry,
      notifySocial: notifySocial ?? this.notifySocial,
      notifyCookingTimers: notifyCookingTimers ?? this.notifyCookingTimers,
      soundEffectsEnabled: soundEffectsEnabled ?? this.soundEffectsEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      measurementSystem: measurementSystem ?? this.measurementSystem,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  static const _boxName = 'settings';
  static const _themeKey = 'themeMode';
  static const _localeKey = 'locale';
  static const _voiceGuideEnabledKey = 'voiceGuideEnabled';
  static const _voiceAutoReadNextStepKey = 'voiceAutoReadNextStep';
  static const _voiceConfirmActionsKey = 'voiceConfirmActions';
  static const _voiceTimerAnnouncementsKey = 'voiceTimerAnnouncements';
  static const _voiceLanguageCodeKey = 'voiceLanguageCode';
  static const _voiceSpeechRateKey = 'voiceSpeechRate';
  static const _notifyRecommendationsKey = 'notifyRecommendations';
  static const _notifyPantryExpiryKey = 'notifyPantryExpiry';
  static const _notifySocialKey = 'notifySocial';
  static const _notifyCookingTimersKey = 'notifyCookingTimers';
  static const _soundEffectsEnabledKey = 'soundEffectsEnabled';
  static const _hapticsEnabledKey = 'hapticsEnabled';
  static const _measurementSystemKey = 'measurementSystem';

  @override
  AppSettingsState build() {
    if (!Hive.isBoxOpen(_boxName)) {
      return const AppSettingsState();
    }
    final box = Hive.box(_boxName);

    final themeIndex =
        box.get(_themeKey, defaultValue: ThemeMode.system.index) as int;
    final localeCode = box.get(_localeKey, defaultValue: 'en') as String;

    return AppSettingsState(
      themeMode: ThemeMode.values[themeIndex],
      locale: Locale(localeCode),
      voiceGuideEnabled:
          box.get(_voiceGuideEnabledKey, defaultValue: true) == true,
      voiceAutoReadNextStep:
          box.get(_voiceAutoReadNextStepKey, defaultValue: true) == true,
      voiceConfirmActions:
          box.get(_voiceConfirmActionsKey, defaultValue: true) == true,
      voiceTimerAnnouncements:
          box.get(_voiceTimerAnnouncementsKey, defaultValue: true) == true,
      voiceLanguageCode:
          box.get(_voiceLanguageCodeKey, defaultValue: 'app') as String,
      voiceSpeechRate: _doubleFromSetting(
        box.get(_voiceSpeechRateKey, defaultValue: 1.0),
      ).clamp(0.6, 1.4),
      notifyRecommendations:
          box.get(_notifyRecommendationsKey, defaultValue: true) == true,
      notifyPantryExpiry:
          box.get(_notifyPantryExpiryKey, defaultValue: true) == true,
      notifySocial: box.get(_notifySocialKey, defaultValue: true) == true,
      notifyCookingTimers:
          box.get(_notifyCookingTimersKey, defaultValue: true) == true,
      soundEffectsEnabled:
          box.get(_soundEffectsEnabledKey, defaultValue: true) == true,
      hapticsEnabled: box.get(_hapticsEnabledKey, defaultValue: true) == true,
      measurementSystem: _normalizeMeasurementSystem(
        box.get(_measurementSystemKey) as String?,
      ),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_themeKey, mode.index);
  }

  Future<void> setLocale(Locale locale) async {
    state = state.copyWith(locale: locale);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_localeKey, locale.languageCode);
  }

  Future<void> setVoiceGuideEnabled(bool enabled) async {
    state = state.copyWith(voiceGuideEnabled: enabled);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_voiceGuideEnabledKey, enabled);
  }

  Future<void> setVoiceAutoReadNextStep(bool enabled) async {
    state = state.copyWith(voiceAutoReadNextStep: enabled);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_voiceAutoReadNextStepKey, enabled);
  }

  Future<void> setVoiceConfirmActions(bool enabled) async {
    state = state.copyWith(voiceConfirmActions: enabled);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_voiceConfirmActionsKey, enabled);
  }

  Future<void> setVoiceTimerAnnouncements(bool enabled) async {
    state = state.copyWith(voiceTimerAnnouncements: enabled);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_voiceTimerAnnouncementsKey, enabled);
  }

  Future<void> setVoiceLanguageCode(String languageCode) async {
    final isSupported = AppLocalizations.supportedLocales.any(
      (loc) => loc.languageCode.toLowerCase() == languageCode.toLowerCase(),
    );
    final normalized = (languageCode == 'app' || isSupported)
        ? languageCode.toLowerCase()
        : 'app';
    state = state.copyWith(voiceLanguageCode: normalized);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_voiceLanguageCodeKey, normalized);
  }

  Future<void> setVoiceSpeechRate(double rate) async {
    final normalized = rate.clamp(0.6, 1.4);
    state = state.copyWith(voiceSpeechRate: normalized);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_voiceSpeechRateKey, normalized);
  }

  Future<void> setNotifyRecommendations(bool enabled) async {
    state = state.copyWith(notifyRecommendations: enabled);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_notifyRecommendationsKey, enabled);
  }

  Future<void> setNotifyPantryExpiry(bool enabled) async {
    state = state.copyWith(notifyPantryExpiry: enabled);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_notifyPantryExpiryKey, enabled);
  }

  Future<void> setNotifySocial(bool enabled) async {
    state = state.copyWith(notifySocial: enabled);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_notifySocialKey, enabled);
  }

  Future<void> setNotifyCookingTimers(bool enabled) async {
    state = state.copyWith(notifyCookingTimers: enabled);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_notifyCookingTimersKey, enabled);
  }

  Future<void> setSoundEffectsEnabled(bool enabled) async {
    state = state.copyWith(soundEffectsEnabled: enabled);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_soundEffectsEnabledKey, enabled);
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    state = state.copyWith(hapticsEnabled: enabled);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_hapticsEnabledKey, enabled);
  }

  Future<void> setMeasurementSystem(String mode) async {
    final normalized = _normalizeMeasurementSystem(mode);
    state = state.copyWith(measurementSystem: normalized);
    if (!Hive.isBoxOpen(_boxName)) return;
    final box = Hive.box(_boxName);
    await box.put(_measurementSystemKey, normalized);
  }

  static String _normalizeMeasurementSystem(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? 'auto';
    if (normalized == 'metric' || normalized == 'imperial') {
      return normalized;
    }
    return 'auto';
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
      AppSettingsNotifier.new,
    );

final themeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(appSettingsProvider.select((s) => s.themeMode));
});

final localeProvider = Provider<Locale>((ref) {
  return ref.watch(appSettingsProvider.select((s) => s.locale));
});

final measurementSystemProvider = Provider<String>((ref) {
  return ref.watch(appSettingsProvider.select((s) => s.measurementSystem));
});

double _doubleFromSetting(Object? value) {
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 1.0;
  return 1.0;
}

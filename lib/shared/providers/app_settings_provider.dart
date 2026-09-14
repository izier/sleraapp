import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../l10n/app_localizations.dart';

class AppSettingsState {
  const AppSettingsState({
    required this.themeMode,
    required this.locale,
    required this.voiceGuideEnabled,
    required this.voiceAutoReadNextStep,
    required this.voiceConfirmActions,
    required this.voiceTimerAnnouncements,
    required this.voiceLanguageCode,
    required this.voiceSpeechRate,
    required this.notifyRecommendations,
    required this.notifyPantryExpiry,
    required this.notifySocial,
    required this.notifyCookingTimers,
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

  @override
  AppSettingsState build() {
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
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final box = Hive.box(_boxName);
    await box.put(_themeKey, mode.index);
  }

  Future<void> setLocale(Locale locale) async {
    state = state.copyWith(locale: locale);
    final box = Hive.box(_boxName);
    await box.put(_localeKey, locale.languageCode);
  }

  Future<void> setVoiceGuideEnabled(bool enabled) async {
    state = state.copyWith(voiceGuideEnabled: enabled);
    final box = Hive.box(_boxName);
    await box.put(_voiceGuideEnabledKey, enabled);
  }

  Future<void> setVoiceAutoReadNextStep(bool enabled) async {
    state = state.copyWith(voiceAutoReadNextStep: enabled);
    final box = Hive.box(_boxName);
    await box.put(_voiceAutoReadNextStepKey, enabled);
  }

  Future<void> setVoiceConfirmActions(bool enabled) async {
    state = state.copyWith(voiceConfirmActions: enabled);
    final box = Hive.box(_boxName);
    await box.put(_voiceConfirmActionsKey, enabled);
  }

  Future<void> setVoiceTimerAnnouncements(bool enabled) async {
    state = state.copyWith(voiceTimerAnnouncements: enabled);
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
    final box = Hive.box(_boxName);
    await box.put(_voiceLanguageCodeKey, normalized);
  }

  Future<void> setVoiceSpeechRate(double rate) async {
    final normalized = rate.clamp(0.6, 1.4);
    state = state.copyWith(voiceSpeechRate: normalized);
    final box = Hive.box(_boxName);
    await box.put(_voiceSpeechRateKey, normalized);
  }

  Future<void> setNotifyRecommendations(bool enabled) async {
    state = state.copyWith(notifyRecommendations: enabled);
    final box = Hive.box(_boxName);
    await box.put(_notifyRecommendationsKey, enabled);
  }

  Future<void> setNotifyPantryExpiry(bool enabled) async {
    state = state.copyWith(notifyPantryExpiry: enabled);
    final box = Hive.box(_boxName);
    await box.put(_notifyPantryExpiryKey, enabled);
  }

  Future<void> setNotifySocial(bool enabled) async {
    state = state.copyWith(notifySocial: enabled);
    final box = Hive.box(_boxName);
    await box.put(_notifySocialKey, enabled);
  }

  Future<void> setNotifyCookingTimers(bool enabled) async {
    state = state.copyWith(notifyCookingTimers: enabled);
    final box = Hive.box(_boxName);
    await box.put(_notifyCookingTimersKey, enabled);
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

double _doubleFromSetting(Object? value) {
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 1.0;
  return 1.0;
}

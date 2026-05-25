import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

class AppSettingsState {
  const AppSettingsState({
    required this.themeMode,
    required this.locale,
  });

  final ThemeMode themeMode;
  final Locale locale;

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    Locale? locale,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  static const _boxName = 'settings';
  static const _themeKey = 'themeMode';
  static const _localeKey = 'locale';

  @override
  AppSettingsState build() {
    final box = Hive.box(_boxName);
    
    final themeIndex = box.get(_themeKey, defaultValue: ThemeMode.system.index) as int;
    final localeCode = box.get(_localeKey, defaultValue: 'en') as String;

    return AppSettingsState(
      themeMode: ThemeMode.values[themeIndex],
      locale: Locale(localeCode),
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
}

final appSettingsProvider = NotifierProvider<AppSettingsNotifier, AppSettingsState>(
  AppSettingsNotifier.new,
);

final themeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(appSettingsProvider.select((s) => s.themeMode));
});

final localeProvider = Provider<Locale>((ref) {
  return ref.watch(appSettingsProvider.select((s) => s.locale));
});

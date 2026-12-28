import 'package:flutter/material.dart';

import 'local_storage_service.dart';

/// Kullanıcının tema ve dil seçimi.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const _themeKey = 'theme_mode';
  static const _languageKey = 'language';

  ThemeMode get themeMode =>
      ThemeMode.values.asNameMap()[LocalStorageService.getString(_themeKey)] ??
      ThemeMode.system;

  /// null ise telefonun dili izlenir.
  String? get chosenLanguage => LocalStorageService.getString(_languageKey);

  /// 'tr' veya 'en'.
  String get language =>
      chosenLanguage ??
      (WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'tr'
          ? 'tr'
          : 'en');

  Future<void> setThemeMode(ThemeMode mode) async {
    await LocalStorageService.setString(_themeKey, mode.name);
    notifyListeners();
  }

  Future<void> setLanguage(String? code) async {
    if (code == null) {
      await LocalStorageService.remove(_languageKey);
    } else {
      await LocalStorageService.setString(_languageKey, code);
    }
    notifyListeners();
  }
}

/// Seçili dile göre metin.
String tr(String turkish, String english) =>
    AppSettings.instance.language == 'tr' ? turkish : english;

/// "3 kişi" / "3 people".
String peopleCount(int n) => tr('$n kişi', n == 1 ? '1 person' : '$n people');

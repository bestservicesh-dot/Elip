import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// État global de l'application : thème, langue, onboarding.
class AppStateProvider extends ChangeNotifier {
  AppStateProvider() {
    _restore();
  }

  static const String _kTheme = 'elip_theme';
  static const String _kLocale = 'elip_locale';
  static const String _kOnboarded = 'elip_onboarded';

  ThemeMode _themeMode = ThemeMode.light;
  Locale _locale = const Locale('fr');
  bool _onboardingDone = false;
  bool _ready = false;

  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;
  bool get isDark => _themeMode == ThemeMode.dark;
  bool get onboardingDone => _onboardingDone;
  bool get ready => _ready;
  String get languageCode => _locale.languageCode;

  Future<void> _restore() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? theme = prefs.getString(_kTheme);
      final String? lang = prefs.getString(_kLocale);
      _onboardingDone = prefs.getBool(_kOnboarded) ?? false;
      if (theme == 'dark') _themeMode = ThemeMode.dark;
      if (theme == 'light') _themeMode = ThemeMode.light;
      if (lang != null) _locale = Locale(lang);
    } catch (_) {
      // Stockage indisponible : on garde les valeurs par défaut.
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    await _persist();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _persist();
  }

  Future<void> setLocale(String code) async {
    _locale = Locale(code);
    notifyListeners();
    await _persist();
  }

  Future<void> completeOnboarding() async {
    _onboardingDone = true;
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kTheme, _themeMode == ThemeMode.dark ? 'dark' : 'light');
      await prefs.setString(_kLocale, _locale.languageCode);
      await prefs.setBool(_kOnboarded, _onboardingDone);
    } catch (_) {
      // Ignoré : mode démo.
    }
  }
}

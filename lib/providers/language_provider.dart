import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';

/// Language Provider for managing app language/localization
class LanguageProvider extends ChangeNotifier {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _languageKey = 'app_language';

  String _currentLanguage = 'en'; // Default to English

  String get currentLanguage => _currentLanguage;

  // Keep this list aligned with AppLocalizations.supportedLocales.
  final Map<String, String> supportedLanguages = {
    'en': 'English',
    'es': 'Spanish',
  };

  /// Load language preference from storage
  Future<void> loadLanguagePreference() async {
    final language = await _storage.read(key: _languageKey);
    if (language != null && supportedLanguages.containsKey(language)) {
      _currentLanguage = language;
      await _setLocale(language);
      notifyListeners();
    }
  }

  /// Set language
  Future<void> setLanguage(String languageCode) async {
    if (supportedLanguages.containsKey(languageCode) &&
        _currentLanguage != languageCode) {
      _currentLanguage = languageCode;
      await _setLocale(languageCode);
      await _saveLanguagePreference();
      notifyListeners();
    }
  }

  /// Set locale for Intl
  Future<void> _setLocale(String languageCode) async {
    final locale = Locale(languageCode);
    Intl.defaultLocale = locale.toString();
  }

  /// Save language preference to storage
  Future<void> _saveLanguagePreference() async {
    await _storage.write(key: _languageKey, value: _currentLanguage);
  }

  /// Get display name for current language
  String get currentLanguageName =>
      supportedLanguages[_currentLanguage] ?? 'English';

  /// Get list of available languages for UI
  List<Map<String, String>> get availableLanguages {
    return supportedLanguages.entries.map((entry) {
      return {'code': entry.key, 'name': entry.value};
    }).toList();
  }
}

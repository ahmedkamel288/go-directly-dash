import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'ar_translations.dart';
import 'en_translations.dart';

import 'package:shared_preferences/shared_preferences.dart';

// Provides SharedPreferences instance asynchronously
final sharedPreferencesProvider = FutureProvider<SharedPreferences>((ref) async {
  return await SharedPreferences.getInstance();
});

/// Current locale state provider
final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider).value;
  return LocaleNotifier(prefs);
});

class LocaleNotifier extends StateNotifier<Locale> {
  final SharedPreferences? _prefs;
  static const _langKey = 'app_lang';

  LocaleNotifier(this._prefs) : super(_loadInitialLocale(_prefs));

  static Locale _loadInitialLocale(SharedPreferences? prefs) {
    if (prefs == null) return const Locale('ar'); // Default to Arabic
    final lang = prefs.getString(_langKey) ?? 'ar';
    return Locale(lang);
  }

  void setArabic() {
    state = const Locale('ar');
    _prefs?.setString(_langKey, 'ar');
  }

  void setEnglish() {
    state = const Locale('en');
    _prefs?.setString(_langKey, 'en');
  }

  void toggle() {
    if (state.languageCode == 'ar') {
      state = const Locale('en');
      _prefs?.setString(_langKey, 'en');
    } else {
      state = const Locale('ar');
      _prefs?.setString(_langKey, 'ar');
    }
  }

  bool get isArabic => state.languageCode == 'ar';
  bool get isEnglish => state.languageCode == 'en';
}

// ─── App Localizations ──────────────────────────────────────────────────────

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('ar'),
    Locale('en'),
  ];

  bool get isArabic => locale.languageCode == 'ar';

  Map<String, String> get _translations =>
      isArabic ? arTranslations : enTranslations;

  String translate(String key) {
    return _translations[key] ?? key;
  }

  // Convenience call operator: context.l10n('key')
  String call(String key) => translate(key);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['ar', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

// ─── Extension for easy access ──────────────────────────────────────────────

extension LocalizationExtension on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  String tr(String key) => AppLocalizations.of(this).translate(key);
  bool get isArabic => AppLocalizations.of(this).isArabic;
  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;
  String get fontFamily =>
      isArabic ? 'Cairo' : 'Outfit';
}

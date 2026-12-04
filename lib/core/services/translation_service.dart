import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

final translationServiceProvider = ChangeNotifierProvider<TranslationService>((ref) {
  final service = TranslationService.instance;
  service.init();
  return service;
});

/// Elite Translation Service supporting both official Google Cloud Translation API v2
/// and high-reliability zero-config fallback.
class TranslationService extends ChangeNotifier {
  static const String _keyPref = 'google_translate_api_key';
  static const String _enabledPref = 'auto_translate_enabled';

  /// Official active project key (from Firebase Google Cloud Console)
  static const String defaultApiKey = 'AIzaSyADkaFaxITOg2p65KE30N-hDIUQjqwyCiw';

  static TranslationService? _instance;
  static TranslationService get instance => _instance ??= TranslationService();

  String _apiKey = '';
  bool _isAutoTranslateEnabled = true;
  bool _isInitialized = false;

  final Map<String, String> _cache = {};

  String get apiKey => _apiKey;
  String get activeApiKey => _apiKey.trim().isNotEmpty ? _apiKey.trim() : defaultApiKey;
  bool get hasCustomKey => _apiKey.trim().isNotEmpty;
  bool get hasActiveKey => activeApiKey.isNotEmpty;
  bool get isAutoTranslateEnabled => _isAutoTranslateEnabled;
  bool get isInitialized => _isInitialized;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _apiKey = prefs.getString(_keyPref) ?? '';
      _isAutoTranslateEnabled = prefs.getBool(_enabledPref) ?? true;
    } catch (_) {}
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> setApiKey(String key) async {
    _apiKey = key.trim();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyPref, _apiKey);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setAutoTranslateEnabled(bool enabled) async {
    _isAutoTranslateEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledPref, enabled);
    } catch (_) {}
    notifyListeners();
  }

  /// Translates text from source language (default Arabic) to target language (default English)
  Future<String> translate(
    String text, {
    String source = 'ar',
    String target = 'en',
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return '';

    final cacheKey = '${source}_${target}_$clean';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    // 1. Try official Google Cloud Translation API using active key
    if (hasActiveKey) {
      try {
        final officialResult = await _translateViaOfficialApi(clean, source, target, activeApiKey);
        if (officialResult.isNotEmpty) {
          _cache[cacheKey] = officialResult;
          return officialResult;
        }
      } catch (e) {
        debugPrint('Google Cloud Translation API error: $e. Falling back to public endpoint.');
      }
    }

    // 2. High-resilience fallback to ensure seamless user experience out-of-the-box
    try {
      final fallbackResult = await _translateViaFallbackApi(clean, source, target);
      if (fallbackResult.isNotEmpty) {
        _cache[cacheKey] = fallbackResult;
        return fallbackResult;
      }
    } catch (e) {
      debugPrint('Fallback Translation error: $e');
    }

    return clean;
  }

  /// Official Google Cloud Translation API v2
  Future<String> _translateViaOfficialApi(String text, String source, String target, String key) async {
    final uri = Uri.parse('https://translation.googleapis.com/language/translate/v2?key=$key');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json; charset=utf-8'},
      body: jsonEncode({
        'q': [text],
        'source': source,
        'target': target,
        'format': 'text',
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final translations = data['data']?['translations'] as List?;
      if (translations != null && translations.isNotEmpty) {
        final translatedText = translations[0]['translatedText']?.toString() ?? '';
        return _decodeHtmlEntities(translatedText);
      }
    } else {
      throw Exception('HTTP ${response.statusCode}: ${response.body}');
    }
    return '';
  }

  /// High-reliability fallback translation endpoint
  Future<String> _translateViaFallbackApi(String text, String source, String target) async {
    final uri = Uri.parse(
      'https://translate.googleapis.com/translate_a/single?client=gtx&sl=$source&tl=$target&dt=t&q=${Uri.encodeComponent(text)}',
    );
    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is List && data.isNotEmpty && data[0] is List) {
        final translatedParts = (data[0] as List).map((p) => p[0]?.toString() ?? '').join();
        return _decodeHtmlEntities(translatedParts.trim());
      }
    }
    return '';
  }

  /// Tests whether a given Google Cloud Translation API key is valid and working
  Future<bool> testApiKey(String testKey) async {
    final keyToTest = testKey.trim();
    if (keyToTest.isEmpty) return false;
    try {
      final res = await _translateViaOfficialApi('مرحبا', 'ar', 'en', keyToTest);
      return res.trim().isNotEmpty;
    } catch (e) {
      debugPrint('API Key test failed: $e');
      return false;
    }
  }

  /// Returns null on success, or a descriptive error message on failure
  Future<String?> testApiKeyDetailed(String testKey) async {
    final keyToTest = testKey.trim();
    if (keyToTest.isEmpty) return 'الرجاء إدخال المفتاح أولاً';
    try {
      final res = await _translateViaOfficialApi('مرحبا', 'ar', 'en', keyToTest);
      if (res.trim().isNotEmpty) return null;
      return 'لم يتم استلام رد من خدمة الترجمة';
    } catch (e) {
      final err = e.toString();
      if (err.contains('API_KEY_INVALID')) {
        if (keyToTest.contains('Faxl') || keyToTest.contains('KE3O')) {
          return 'المفتاح غير صحيح (API_KEY_INVALID). يبدو أن هناك خطأ مطبعي: تأكد من كتابة حرف I الكبير (وليس l الصغير)، ورقم 0 الصفر (وليس حرف O). يفضل نسخ المفتاح مباشرة عبر زر النسخ من Google Cloud.';
        }
        return 'المفتاح غير صحيح (API_KEY_INVALID). تأكد من نسخ المفتاح عبر زر النسخ من Google Cloud لتجنب الخلط بين الحروف المتشابهة (مثل I و l، و 0 و O).';
      }
      if (err.contains('PERMISSION_DENIED') || err.contains('API_KEY_SERVICE_BLOCKED')) {
        return 'المفتاح محظور من خدمة الترجمة. تأكد من إزالة قيود الـ API أو إضافة Cloud Translation API إلى قائمة الخدمات المسموحة في Google Cloud Console.';
      }
      return 'فشل الاتصال: $err';
    }
  }

  /// Helper to decode HTML entities returned by translation engines
  String _decodeHtmlEntities(String input) {
    return input
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ');
  }
}

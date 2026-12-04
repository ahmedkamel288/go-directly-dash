import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

final exchangeRateProvider = ChangeNotifierProvider<ExchangeRateService>((ref) {
  return ExchangeRateService.instance;
});

class ExchangeRateService extends ChangeNotifier {
  static final ExchangeRateService instance = ExchangeRateService._internal();
  factory ExchangeRateService() => instance;

  ExchangeRateService._internal() {
    _loadFromCache();
  }

  static const String _primaryUrl = 'https://open.er-api.com/v6/latest/USD';
  static const String _secondaryUrl = 'https://api.exchangerate-api.com/v4/latest/USD';
  static const String _cacheKey = 'cached_exchange_rates_usd_dash';
  static const String _cacheTimeKey = 'cached_exchange_rates_timestamp_dash';

  Map<String, double> _rates = {
    'USD': 1.0,
  };
  bool _isLoaded = false;
  DateTime? _lastFetch;

  bool get isLoaded => _isLoaded;
  DateTime? get lastFetch => _lastFetch;
  Map<String, double> get rates => Map.unmodifiable(_rates);

  Future<void> init() async {
    await _loadFromCache();
    await fetchRates();
  }

  Future<void> _loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(_cacheKey);
      final cachedTimeStr = prefs.getString(_cacheTimeKey);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        final Map<String, dynamic> decoded = json.decode(cachedJson);
        final ratesMap = <String, double>{'USD': 1.0};
        decoded.forEach((key, val) {
          if (val is num) ratesMap[key.toUpperCase()] = val.toDouble();
        });
        if (ratesMap.length > 5) {
          _rates = ratesMap;
          _isLoaded = true;
          if (cachedTimeStr != null) {
            _lastFetch = DateTime.tryParse(cachedTimeStr);
          }
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error loading cached exchange rates in dash: $e');
    }
  }

  Future<void> fetchRates({bool force = false}) async {
    if (!force && _isLoaded && _lastFetch != null && DateTime.now().difference(_lastFetch!).inMinutes < 30) {
      return;
    }

    bool success = await _tryFetchFromUrl(_primaryUrl);
    if (!success) {
      success = await _tryFetchFromUrl(_secondaryUrl);
    }

    if (success) {
      _isLoaded = true;
      _lastFetch = DateTime.now();
      notifyListeners();

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, json.encode(_rates));
        await prefs.setString(_cacheTimeKey, _lastFetch!.toIso8601String());
      } catch (e) {
        debugPrint('Error saving exchange rates cache in dash: $e');
      }
    }
  }

  Future<bool> _tryFetchFromUrl(String url) async {
    try {
      final response = await http
          .get(Uri.parse(url), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data != null && data['rates'] != null && data['rates'] is Map) {
          final rawRates = data['rates'] as Map;
          final ratesMap = <String, double>{'USD': 1.0};
          rawRates.forEach((k, v) {
            if (v is num) {
              ratesMap[k.toString().toUpperCase()] = v.toDouble();
            }
          });
          if (ratesMap.containsKey('JPY') && ratesMap.containsKey('SAR')) {
            _rates = ratesMap;
            return true;
          }
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch exchange rates from $url: $e');
    }
    return false;
  }

  static String normalizeCurrency(String code) {
    final c = code.trim().toUpperCase();
    if (c == 'RM' || c == 'MYR') return 'MYR';
    if (c == 'PESO' || c == 'PHP' || c == '₱') return 'PHP';
    if (c == 'R' || c == 'ZAR') return 'ZAR';
    if (c == '¥' || c == 'JPY') return 'JPY';
    if (c == '€' || c == 'EUR') return 'EUR';
    if (c == '£' || c == 'GBP') return 'GBP';
    if (c == r'$' || c == 'USD') return 'USD';
    return c;
  }

  double convert(double amountInMYR, String toCurrency) {
    return convertAny(amountInMYR, 'MYR', toCurrency);
  }

  double convertAny(double amount, String fromCurrency, String toCurrency) {
    if (amount == 0) return 0.0;
    final from = normalizeCurrency(fromCurrency);
    final to = normalizeCurrency(toCurrency);
    if (from == to) return amount;

    final fromRateToUsd = _rates[from] ?? 1.0;
    final toRateToUsd = _rates[to] ?? 1.0;

    if (fromRateToUsd <= 0) return amount;
    final amountInUsd = amount / fromRateToUsd;
    return amountInUsd * toRateToUsd;
  }

  double getRate(String fromCurrency, String toCurrency) {
    return convertAny(1.0, fromCurrency, toCurrency);
  }
}

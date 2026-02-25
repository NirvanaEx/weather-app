import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class WeatherLocalCache {
  static const _cacheKey = 'last_weather_forecast';

  Future<void> saveRawForecast(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(data);
    await prefs.setString(_cacheKey, raw);
  }

  Future<Map<String, dynamic>?> readRawForecast() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return null;
  }
}

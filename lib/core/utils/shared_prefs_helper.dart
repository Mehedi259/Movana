import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefsHelper {
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _cityKey = 'pref_city';
  static const String _latKey = 'pref_lat';
  static const String _lngKey = 'pref_lng';
  static const String _radiusKey = 'pref_radius_km';
  static const String _preciseKey = 'pref_use_precise';
  static const String _nearbyCitiesKey = 'pref_show_nearby';

  static Future<void> saveTokens({required String access, String? refresh}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessTokenKey, access);
    if (refresh != null) {
      await prefs.setString(_refreshTokenKey, refresh);
    }
  }

  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_accessTokenKey);
  }

  static Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_refreshTokenKey);
  }

  static Future<void> clearTokens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
  }

  static Future<void> saveLocationPrefs({
    required String city,
    required double lat,
    required double lng,
    required double radiusKm,
    required bool usePrecise,
    required bool showNearby,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
    await prefs.setDouble(_latKey, lat);
    await prefs.setDouble(_lngKey, lng);
    await prefs.setDouble(_radiusKey, radiusKm);
    await prefs.setBool(_preciseKey, usePrecise);
    await prefs.setBool(_nearbyCitiesKey, showNearby);
  }

  static Future<Map<String, dynamic>> getLocationPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'city': prefs.getString(_cityKey) ?? 'Quito, Ecuador',
      'lat': prefs.getDouble(_latKey) ?? -0.180653,
      'lng': prefs.getDouble(_lngKey) ?? -78.467838,
      'radiusKm': prefs.getDouble(_radiusKey) ?? 25.0,
      'usePrecise': prefs.getBool(_preciseKey) ?? true,
      'showNearby': prefs.getBool(_nearbyCitiesKey) ?? true,
    };
  }
}

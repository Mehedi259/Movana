import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/movana_cities.dart';
import '../../../core/utils/movana_helpers.dart';
import '../../../core/utils/shared_prefs_helper.dart';

class HomeService {
  static Future<Map<String, dynamic>> getCreditStatus() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.creditStatus));
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<List<MovanaCity>> getCities() async {
    try {
      final response = await ApiClient.get(
        Uri.parse(ApiConstants.cities),
        authenticated: false,
      );
      final raw = _processListResponse(response);
      final parsed = <MovanaCity>[];
      for (final item in raw) {
        if (item is Map && item['name'] != null && item['is_active'] != false) {
          parsed.add(MovanaCity.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      if (parsed.isNotEmpty) {
        ecuadorCities = parsed;
      }
    } catch (_) {
      // Keep fallback ecuadorCities cleanly
    }
    return ecuadorCities;
  }

  static Future<List<dynamic>> getCategories() async {
    try {
      final response = await ApiClient.get(
        Uri.parse(ApiConstants.categories),
        authenticated: false,
      );
      return _processListResponse(response);
    } catch (_) {
      return [];
    }
  }

  static Future<List<dynamic>> getClasses({String? city}) async {
    try {
      final base = Uri.parse(ApiConstants.classes);
      final uri = (city != null && city.trim().isNotEmpty)
          ? base.replace(queryParameters: {'city': city.trim()})
          : base;
      final response = await ApiClient.get(uri);
      return _processListResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<List<dynamic>> getStudios({
    double? lat,
    double? lng,
    String? city,
    double? radiusKm,
    double? swLat,
    double? swLng,
    double? neLat,
    double? neLng,
  }) async {
    try {
      final locPrefs = await SharedPrefsHelper.getLocationPrefs();
      final double targetLat = lat ?? (locPrefs['lat'] as double);
      final double targetLng = lng ?? (locPrefs['lng'] as double);

      final params = <String, String>{
        'latitude': '$targetLat',
        'longitude': '$targetLng',
        if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
        if (radiusKm != null && radiusKm > 0) 'radius': '$radiusKm',
        if (swLat != null && swLng != null && neLat != null && neLng != null) ...{
          'sw_lat': '$swLat',
          'sw_lng': '$swLng',
          'ne_lat': '$neLat',
          'ne_lng': '$neLng',
        },
      };
      final uri = Uri.parse(ApiConstants.allStudios).replace(queryParameters: params);
      final response = await ApiClient.get(uri);
      if (response.statusCode == 200) {
        return _processListResponse(response);
      }
      final fallback = await ApiClient.get(
        Uri.parse(ApiConstants.nearbyStudios(targetLat, targetLng, radiusKm ?? 35)),
      );
      return _processListResponse(fallback);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static void _handleException(dynamic e) {
    if (!e.toString().startsWith('Exception: ')) {
      throw Exception(MovanaHelpers.formatError(e));
    }
  }

  static Map<String, dynamic> _processResponse(http.Response response) {
    if (response.body.isEmpty) return {};
    final decoded = json.decode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded is Map ? decoded as Map<String, dynamic> : {'data': decoded};
    } else {
      throw Exception(_extractErrorMessage(decoded));
    }
  }

  static List<dynamic> _processListResponse(http.Response response) {
    if (response.body.isEmpty) return [];
    final decoded = json.decode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is List) return decoded;
      if (decoded is Map && decoded.containsKey('results')) return decoded['results'] as List;
      if (decoded is Map && decoded.containsKey('data')) return decoded['data'] as List;
      return [decoded];
    } else {
      throw Exception(_extractErrorMessage(decoded));
    }
  }

  static String _extractErrorMessage(dynamic decoded) {
    if (decoded is Map) {
      if (decoded.containsKey('errors') && decoded['errors'] is Map) {
        final errors = decoded['errors'] as Map;
        if (errors.containsKey('non_field_errors')) {
          return (errors['non_field_errors'] as List).join('\n');
        } else {
          return errors.values.first.toString();
        }
      } else if (decoded.containsKey('detail')) {
        return decoded['detail'].toString();
      } else if (decoded.containsKey('message')) {
        return decoded['message'].toString();
      }
    }
    return decoded.toString();
  }
}

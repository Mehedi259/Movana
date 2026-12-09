import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/movana_cities.dart';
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

  static Future<List<dynamic>> getClasses() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.classes));
      return _processListResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<List<dynamic>> getStudios({double? lat, double? lng}) async {
    try {
      final locPrefs = await SharedPrefsHelper.getLocationPrefs();
      final double targetLat = lat ?? (locPrefs['lat'] as double);
      final double targetLng = lng ?? (locPrefs['lng'] as double);

      final uri = Uri.parse(
        '${ApiConstants.allStudios}?latitude=$targetLat&longitude=$targetLng',
      );
      final response = await ApiClient.get(uri);
      if (response.statusCode == 200) {
        return _processListResponse(response);
      }
      // Fallback to /studios/nearby/ anchored around Quito / saved prefs
      final fallback = await ApiClient.get(
        Uri.parse(ApiConstants.nearbyStudios(targetLat, targetLng, 20000)),
      );
      return _processListResponse(fallback);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static void _handleException(dynamic e) {
    if (!e.toString().startsWith('Exception: ')) {
      throw Exception('Failed to connect to server.');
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

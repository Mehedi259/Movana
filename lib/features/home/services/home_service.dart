import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/shared_prefs_helper.dart';

class HomeService {
  static Future<Map<String, String>> _getHeaders() async {
    final token = await SharedPrefsHelper.getAccessToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> getCreditStatus() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.creditStatus),
        headers: await _getHeaders(),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<List<dynamic>> getCategories() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.categories),
        headers: {'Content-Type': 'application/json'},
      );
      return _processListResponse(response);
    } catch (_) {
      return [];
    }
  }

  static Future<List<dynamic>> getClasses() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.classes),
        headers: await _getHeaders(),
      );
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
      final response = await http.get(uri, headers: await _getHeaders());
      if (response.statusCode == 200) {
        return _processListResponse(response);
      }
      // Fallback to /studios/nearby/ anchored around Quito / saved prefs
      final fallback = await http.get(
        Uri.parse(ApiConstants.nearbyStudios(targetLat, targetLng, 20000)),
        headers: await _getHeaders(),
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

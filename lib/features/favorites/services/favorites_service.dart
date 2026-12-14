import 'dart:convert';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/shared_prefs_helper.dart';

class FavoritesService {
  static List<dynamic> _extractList(String body) {
    final decoded = jsonDecode(body);
    if (decoded is List) return decoded;
    if (decoded is Map && decoded['results'] is List) return decoded['results'] as List<dynamic>;
    if (decoded is Map && decoded['data'] is List) return decoded['data'] as List<dynamic>;
    return [];
  }

  static Future<List<dynamic>> getFavoriteStudios() async {
    final token = await SharedPrefsHelper.getAccessToken();
    if (token == null) throw Exception('Sesión expirada.');

    final response = await ApiClient.get(Uri.parse(ApiConstants.favoriteStudios));

    if (response.statusCode == 200) {
      return _extractList(utf8.decode(response.bodyBytes));
    } else {
      throw Exception('No se pudieron cargar los aliados favoritos (${response.statusCode}).');
    }
  }

  static Future<List<dynamic>> getFavoriteClasses() async {
    final token = await SharedPrefsHelper.getAccessToken();
    if (token == null) throw Exception('Sesión expirada.');

    final response = await ApiClient.get(Uri.parse(ApiConstants.favoriteClasses));

    if (response.statusCode == 200) {
      return _extractList(utf8.decode(response.bodyBytes));
    } else {
      throw Exception('No se pudieron cargar las experiencias favoritas (${response.statusCode}).');
    }
  }

  static Future<bool> toggleFavoriteStudio(int id, {bool? desiredState}) async {
    final token = await SharedPrefsHelper.getAccessToken();
    if (token == null) throw Exception('Sesión expirada.');

    final response = await ApiClient.post(
      Uri.parse(ApiConstants.toggleFavoriteStudio(id)),
      body: desiredState != null ? jsonEncode({'is_favorite': desiredState}) : null,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decodedData = utf8.decode(response.bodyBytes);
      final jsonResponse = jsonDecode(decodedData);
      return jsonResponse['is_favorite'] == true;
    } else {
      throw Exception('No se pudo actualizar favorito (${response.statusCode}).');
    }
  }

  static Future<bool> toggleFavoriteClass(int id, {bool? desiredState}) async {
    final token = await SharedPrefsHelper.getAccessToken();
    if (token == null) throw Exception('Sesión expirada.');

    final response = await ApiClient.post(
      Uri.parse(ApiConstants.toggleFavoriteClass(id)),
      body: desiredState != null ? jsonEncode({'is_favorite': desiredState}) : null,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decodedData = utf8.decode(response.bodyBytes);
      final jsonResponse = jsonDecode(decodedData);
      return jsonResponse['is_favorite'] == true;
    } else {
      throw Exception('No se pudo actualizar favorito (${response.statusCode}).');
    }
  }
}

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/shared_prefs_helper.dart';

class ProfileService {
  static Future<Map<String, String>> _getHeaders() async {
    final token = await SharedPrefsHelper.getAccessToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> getProfile() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.profile),
        headers: await _getHeaders(),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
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

  static Future<List<dynamic>> getPlans() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.subscriptionPlans),
        headers: await _getHeaders(),
      );
      return _processListResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<List<dynamic>> getCreditPacks() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.creditPacks),
        headers: await _getHeaders(),
      );
      return _processListResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>?> getMySubscription() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.mySubscription),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 404) return null;
      return _processResponse(response);
    } catch (e) {
      return null;
    }
  }

  static Future<List<dynamic>> getCreditHistory() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.creditHistory),
        headers: await _getHeaders(),
      );
      return _processListResponse(response);
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> data, {
    File? imageFile,
  }) async {
    try {
      if (imageFile != null) {
        final token = await SharedPrefsHelper.getAccessToken();
        var request = http.MultipartRequest('PATCH', Uri.parse(ApiConstants.profile));

        request.headers.addAll({
          if (token != null) 'Authorization': 'Bearer $token',
        });

        data.forEach((key, value) {
          if (value != null) {
            request.fields[key] = value.toString();
          }
        });

        request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));

        var streamedResponse = await request.send();
        var response = await http.Response.fromStream(streamedResponse);
        return _processResponse(response);
      } else {
        final response = await http.patch(
          Uri.parse(ApiConstants.profile),
          headers: await _getHeaders(),
          body: json.encode(data),
        );
        return _processResponse(response);
      }
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.changePassword),
        headers: await _getHeaders(),
        body: json.encode({
          "current_password": currentPassword,
          "new_password": newPassword,
          "confirm_new_password": confirmNewPassword,
        }),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> logout() async {
    try {
      final refresh = await SharedPrefsHelper.getRefreshToken();
      final response = await http.post(
        Uri.parse(ApiConstants.logout),
        headers: await _getHeaders(),
        body: refresh != null ? json.encode({'refresh': refresh}) : null,
      );
      await SharedPrefsHelper.clearTokens();
      return _processResponse(response);
    } catch (e) {
      await SharedPrefsHelper.clearTokens();
      return {'detail': 'Logged out'};
    }
  }

  static Future<Map<String, dynamic>> subscribeToPlan(
    int planId, {
    bool useFreeTrial = false,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.subscribe),
        headers: await _getHeaders(),
        body: json.encode({
          'plan_id': planId,
          'use_free_trial': useFreeTrial,
          'payment_reference': 'movana_app_${DateTime.now().millisecondsSinceEpoch}',
        }),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> buyCreditsPack(int packId) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.buyCredits),
        headers: await _getHeaders(),
        body: json.encode({
          'pack_id': packId,
          'payment_reference': 'movana_pack_${DateTime.now().millisecondsSinceEpoch}',
        }),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> cancelSubscription() async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.cancelSubscription),
        headers: await _getHeaders(),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> submitSupportTicket({
    required String subject,
    required String email,
    required String message,
    File? attachment,
  }) async {
    try {
      final token = await SharedPrefsHelper.getAccessToken();
      if (attachment != null) {
        var req = http.MultipartRequest('POST', Uri.parse(ApiConstants.contactSupport));
        if (token != null) req.headers['Authorization'] = 'Bearer $token';
        req.fields['subject'] = subject;
        req.fields['email'] = email;
        req.fields['message'] = message;
        req.fields['category'] = 'App User Support';
        req.files.add(await http.MultipartFile.fromPath('attachment', attachment.path));
        final streamed = await req.send();
        final resp = await http.Response.fromStream(streamed);
        return _processResponse(resp);
      } else {
        final uri = token != null ? ApiConstants.supportTickets : ApiConstants.contactSupport;
        final body = token != null
            ? {
                'subject': subject,
                'sender_email': email,
                'message': message,
                'category': 'App User Support',
                'studio_name': 'Movana App',
                'priority': 'normal',
              }
            : {
                'subject': subject,
                'email': email,
                'message': message,
                'category': 'App User Support',
              };
        final response = await http.post(
          Uri.parse(uri),
          headers: await _getHeaders(),
          body: json.encode(body),
        );
        return _processResponse(response);
      }
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> deleteAccount() async {
    try {
      final response = await http.delete(
        Uri.parse(ApiConstants.deleteAccount),
        headers: await _getHeaders(),
      );
      await SharedPrefsHelper.clearTokens();
      return _processResponse(response);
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

  static Map<String, dynamic> _processResponse(http.Response response) {
    if (response.body.isEmpty) return {};
    final decoded = json.decode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded is Map ? decoded as Map<String, dynamic> : {'data': decoded};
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
      } else if (decoded.containsKey('error')) {
        return decoded['error'].toString();
      } else if (decoded.containsKey('detail')) {
        return decoded['detail'].toString();
      } else if (decoded.containsKey('message')) {
        return decoded['message'].toString();
      }
    }
    return decoded.toString();
  }
}

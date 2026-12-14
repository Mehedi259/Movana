import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/movana_helpers.dart';
import '../../../core/utils/shared_prefs_helper.dart';

class AuthService {
  static final Map<String, String> _headers = {
    'Content-Type': 'application/json',
  };

  /// Register a new user
  static Future<Map<String, dynamic>> register({
    required String email,
    required String name,
    required String password,
    required String passwordConfirm,
    String? phone,
    String? referralCode,
  }) async {
    try {
      final payload = <String, dynamic>{
        "email": email,
        "name": name,
        "full_name": name,
        "password": password,
        "password2": passwordConfirm,
      };
      if (phone != null && phone.trim().isNotEmpty) {
        payload["phone"] = phone.trim();
      }
      if (referralCode != null && referralCode.trim().isNotEmpty) {
        payload["referral_code"] = referralCode.trim().toUpperCase();
      }

      final response = await http.post(
        Uri.parse(ApiConstants.register),
        headers: _headers,
        body: json.encode(payload),
      );

      final data = _processResponse(response);
      if (data.containsKey('access') && data.containsKey('refresh')) {
        await SharedPrefsHelper.saveTokens(
          access: data['access'],
          refresh: data['refresh'],
        );
      }
      return data;
    } catch (e) {
      if (e.toString().startsWith('Exception: ')) rethrow;
      throw Exception(MovanaHelpers.formatError(e));
    }
  }

  /// Verify Signup OTP
  static Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.verifyOtp),
        headers: _headers,
        body: json.encode({
          "email": email,
          "otp": otp,
        }),
      );

      final data = _processResponse(response);
      if (data.containsKey('access') && data.containsKey('refresh')) {
        await SharedPrefsHelper.saveTokens(
          access: data['access'],
          refresh: data['refresh'],
        );
      }
      return data;
    } catch (e) {
      if (e.toString().startsWith('Exception: ')) rethrow;
      throw Exception(MovanaHelpers.formatError(e));
    }
  }

  /// Resend Signup OTP
  static Future<Map<String, dynamic>> resendOtp(String email) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.resendOtp),
        headers: _headers,
        body: json.encode({"email": email}),
      );
      final data = _processResponse(response);
      if (data.containsKey('access') && data.containsKey('refresh')) {
        await SharedPrefsHelper.saveTokens(
          access: data['access'],
          refresh: data['refresh'],
        );
      }
      return data;
    } catch (e) {
      if (e.toString().startsWith('Exception: ')) rethrow;
      throw Exception(MovanaHelpers.formatError(e));
    }
  }

  /// Login User
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.login),
        headers: _headers,
        body: json.encode({
          "email": email,
          "password": password,
        }),
      );

      final data = _processResponse(response);

      if (data.containsKey('access')) {
        await SharedPrefsHelper.saveTokens(
          access: data['access'],
          refresh: data['refresh'],
        );
      }
      return data;
    } catch (e) {
      if (e.toString().startsWith('Exception: ')) rethrow;
      throw Exception(MovanaHelpers.formatError(e));
    }
  }

  /// Forgot Password - Send OTP Email
  static Future<Map<String, dynamic>> forgotPassword(String email) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.forgetPassword),
        headers: _headers,
        body: json.encode({"email": email}),
      );
      final data = _processResponse(response);
      if (data.containsKey('access') && data.containsKey('refresh')) {
        await SharedPrefsHelper.saveTokens(
          access: data['access'],
          refresh: data['refresh'],
        );
      }
      return data;
    } catch (e) {
      if (e.toString().startsWith('Exception: ')) rethrow;
      throw Exception(MovanaHelpers.formatError(e));
    }
  }

  /// Verify Password Reset OTP -> returns {'reset_token': '...'}
  static Future<Map<String, dynamic>> verifyResetPasswordOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.resetPasswordOtp),
        headers: _headers,
        body: json.encode({
          "email": email,
          "otp": otp,
        }),
      );
      final data = _processResponse(response);
      if (data.containsKey('access') && data.containsKey('refresh')) {
        await SharedPrefsHelper.saveTokens(
          access: data['access'],
          refresh: data['refresh'],
        );
      }
      return data;
    } catch (e) {
      if (e.toString().startsWith('Exception: ')) rethrow;
      throw Exception(MovanaHelpers.formatError(e));
    }
  }

  /// Complete Password Reset with reset_token
  static Future<Map<String, dynamic>> setNewPassword({
    required String resetToken,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.resetNewPassword),
        headers: _headers,
        body: json.encode({
          "reset_token": resetToken,
          "new_password": newPassword,
          "new_password2": confirmNewPassword,
        }),
      );
      final data = _processResponse(response);
      if (data.containsKey('access') && data.containsKey('refresh')) {
        await SharedPrefsHelper.saveTokens(
          access: data['access'],
          refresh: data['refresh'],
        );
      }
      return data;
    } catch (e) {
      if (e.toString().startsWith('Exception: ')) rethrow;
      throw Exception(MovanaHelpers.formatError(e));
    }
  }

  /// Helper to process HTTP responses
  static Map<String, dynamic> _processResponse(http.Response response) {
    if (response.body.isEmpty) {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'message': 'Success'};
      }
      throw Exception('Error: ${response.statusCode}');
    }

    final decoded = json.decode(utf8.decode(response.bodyBytes));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded is Map ? decoded as Map<String, dynamic> : {'data': decoded};
    } else {
      String errorMsg = 'Ocurrió un error inesperado.';
      if (decoded is Map) {
        if (decoded.containsKey('errors') && decoded['errors'] is Map) {
          final errors = decoded['errors'] as Map;
          if (errors.containsKey('non_field_errors')) {
            errorMsg = (errors['non_field_errors'] as List).join('\n');
          } else {
            errorMsg = errors.values.first.toString();
          }
        } else if (decoded.containsKey('non_field_errors')) {
          errorMsg = (decoded['non_field_errors'] as List).join('\n');
        } else if (decoded.containsKey('detail')) {
          errorMsg = decoded['detail'].toString();
        } else if (decoded.containsKey('message')) {
          errorMsg = decoded['message'].toString();
        } else {
          errorMsg = decoded.values.first.toString();
        }
      }
      throw Exception(MovanaHelpers.formatError(errorMsg));
    }
  }
}

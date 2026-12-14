import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import '../utils/shared_prefs_helper.dart';

/// Centralized HTTP helper that automatically refreshes expired access JWTs
/// via `/accounts/user/token/refresh/` and coalesces concurrent 401 refreshes.
class ApiClient {
  static Future<bool>? _refreshFuture;

  static Future<Map<String, String>> buildHeaders({
    bool authenticated = true,
  }) async {
    final token = authenticated ? await SharedPrefsHelper.getAccessToken() : null;
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static const Duration _timeout = Duration(seconds: 25);

  static Future<bool> refreshAccessToken() async {
    if (_refreshFuture != null) {
      return await _refreshFuture!;
    }
    final completer = Completer<bool>();
    _refreshFuture = completer.future;
    try {
      final refresh = await SharedPrefsHelper.getRefreshToken();
      if (refresh == null || refresh.isEmpty) {
        completer.complete(false);
        return false;
      }
      final resp = await http
          .post(
            Uri.parse(ApiConstants.tokenRefresh),
            headers: const {'Content-Type': 'application/json'},
            body: json.encode({'refresh': refresh}),
          )
          .timeout(_timeout);
      if (resp.statusCode == 200 && resp.body.isNotEmpty) {
        final data = json.decode(utf8.decode(resp.bodyBytes));
        if (data is Map && data['access'] is String && (data['access'] as String).isNotEmpty) {
          final newAccess = data['access'] as String;
          final newRefresh =
              (data['refresh'] is String && (data['refresh'] as String).isNotEmpty)
                  ? data['refresh'] as String
                  : refresh;
          await SharedPrefsHelper.saveTokens(
            access: newAccess,
            refresh: newRefresh,
          );
          completer.complete(true);
          return true;
        }
      }
      if (resp.statusCode == 401 || resp.statusCode == 400 || resp.statusCode == 403) {
        await SharedPrefsHelper.clearTokens();
      }
      completer.complete(false);
      return false;
    } catch (_) {
      if (!completer.isCompleted) completer.complete(false);
      return false;
    } finally {
      _refreshFuture = null;
    }
  }

  static Future<http.Response> _sendWithRetry(
    Future<http.Response> Function(Map<String, String> headers) requestFn, {
    bool authenticated = true,
  }) async {
    var resp = await requestFn(await buildHeaders(authenticated: authenticated));
    if (authenticated && resp.statusCode == 401) {
      final refreshed = await refreshAccessToken();
      if (refreshed) {
        resp = await requestFn(await buildHeaders(authenticated: true));
      }
    }
    return resp;
  }

  static Future<http.Response> get(Uri uri, {bool authenticated = true}) {
    return _sendWithRetry(
      (h) => http.get(uri, headers: h).timeout(_timeout),
      authenticated: authenticated,
    );
  }

  static Future<http.Response> post(
    Uri uri, {
    Object? body,
    bool authenticated = true,
  }) {
    return _sendWithRetry(
      (h) => http.post(uri, headers: h, body: body).timeout(_timeout),
      authenticated: authenticated,
    );
  }

  static Future<http.Response> patch(
    Uri uri, {
    Object? body,
    bool authenticated = true,
  }) {
    return _sendWithRetry(
      (h) => http.patch(uri, headers: h, body: body).timeout(_timeout),
      authenticated: authenticated,
    );
  }

  static Future<http.Response> put(
    Uri uri, {
    Object? body,
    bool authenticated = true,
  }) {
    return _sendWithRetry(
      (h) => http.put(uri, headers: h, body: body).timeout(_timeout),
      authenticated: authenticated,
    );
  }

  static Future<http.Response> delete(Uri uri, {bool authenticated = true}) {
    return _sendWithRetry(
      (h) => http.delete(uri, headers: h).timeout(_timeout),
      authenticated: authenticated,
    );
  }

  static Future<http.Response> sendMultipart(
    Future<http.MultipartRequest> Function(String? token) builder,
  ) async {
    var token = await SharedPrefsHelper.getAccessToken();
    var req = await builder(token);
    var resp = await http.Response.fromStream(await req.send().timeout(_timeout));
    if (resp.statusCode == 401) {
      final refreshed = await refreshAccessToken();
      if (refreshed) {
        token = await SharedPrefsHelper.getAccessToken();
        req = await builder(token);
        resp = await http.Response.fromStream(await req.send().timeout(_timeout));
      }
    }
    return resp;
  }
}


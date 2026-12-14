import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/movana_helpers.dart';

class BookingService {
  static Future<Map<String, dynamic>> bookClass(int classId, {String? sessionDate}) async {
    try {
      final payload = <String, dynamic>{'class_id': classId};
      if (sessionDate != null && sessionDate.trim().isNotEmpty) {
        payload['session_date'] = sessionDate.trim();
      }
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.bookClass),
        body: json.encode(payload),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getCategorizedBookings() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.bookingsStatus));
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getBookingDetails(int bookingId) async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.bookingDetails(bookingId)));
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> cancelBooking(int bookingId) async {
    try {
      final response = await ApiClient.post(Uri.parse(ApiConstants.cancelBooking(bookingId)));
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> submitReview({
    required int classId,
    required int rating,
    required String comment,
  }) async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.classReviews(classId)),
        body: json.encode({
          'rating': rating,
          'comment': comment,
        }),
      );
      return _processResponse(response);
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
    if (response.body.isEmpty) {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'message': 'Operación exitosa'};
      }
      throw Exception('Error del servidor (${response.statusCode}).');
    }

    dynamic decoded;
    try {
      decoded = json.decode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw Exception('Error del servidor (${response.statusCode}). Intenta nuevamente.');
    }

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
        } else if (decoded.containsKey('detail')) {
          errorMsg = decoded['detail'].toString();
        } else if (decoded.containsKey('error')) {
          errorMsg = decoded['error'].toString();
        } else if (decoded.containsKey('message')) {
          errorMsg = decoded['message'].toString();
        } else if (decoded.isNotEmpty) {
          errorMsg = decoded.values.first.toString();
        }
      }
      throw Exception(MovanaHelpers.formatError(errorMsg));
    }
  }
}

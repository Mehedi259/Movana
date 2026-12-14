import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/shared_prefs_helper.dart';

class ProfileService {
  static Future<Map<String, dynamic>> getProfile() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.profile));
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getCreditStatus() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.creditStatus));
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<List<dynamic>> getPlans() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.subscriptionPlans));
      return _processListResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<List<dynamic>> getCreditPacks() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.creditPacks));
      return _processListResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>?> getMySubscription() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.mySubscription));
      if (response.statusCode == 404) return null;
      return _processResponse(response);
    } catch (e) {
      return null;
    }
  }

  static Future<List<dynamic>> getCreditHistory() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.creditHistory));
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
        final response = await ApiClient.sendMultipart((token) async {
          var request = http.MultipartRequest('PATCH', Uri.parse(ApiConstants.profile));
          if (token != null) request.headers['Authorization'] = 'Bearer $token';
          data.forEach((key, value) {
            if (value != null) {
              request.fields[key] = value.toString();
            }
          });
          request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));
          return request;
        });
        return _processResponse(response);
      } else {
        final response = await ApiClient.patch(
          Uri.parse(ApiConstants.profile),
          body: json.encode(data),
        );
        return _processResponse(response);
      }
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> requestEmailChange(String newEmail) async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.requestEmailChange),
        body: json.encode({'new_email': newEmail.trim()}),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> verifyEmailChange(String otp) async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.verifyEmailChange),
        body: json.encode({'otp': otp.trim()}),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getBillingInfo() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.billingInfo));
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> saveBillingInfo(Map<String, dynamic> billing) async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.billingInfo),
        body: json.encode(billing),
      );
      return _processResponse(response);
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
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.changePassword),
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
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.logout),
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
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.subscribe),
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
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.buyCredits),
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

  static Future<Map<String, dynamic>> upgradePlan({
    required int planId,
    String timing = 'now',
  }) async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.upgradePlan),
        body: json.encode({
          'plan_id': planId,
          'timing': timing,
          'payment_reference': 'movana_upg_${DateTime.now().millisecondsSinceEpoch}',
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
      final response = await ApiClient.post(Uri.parse(ApiConstants.cancelSubscription));
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  // -------------------------------------------------------------------------
  // Nuvei Ecuador (Paymentez) Payment Methods & Checkout Flows
  // -------------------------------------------------------------------------

  static Future<Map<String, dynamic>> getNuveiConfig() async {
    try {
      final response = await ApiClient.get(
        Uri.parse(ApiConstants.nuveiConfig),
        authenticated: false,
      );
      return _processResponse(response);
    } catch (_) {
      return {'environment': 'staging', 'iva_rate': 0.15};
    }
  }

  static Future<List<dynamic>> getSavedCards() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.paymentCards));
      return _processListResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> addCardDirect({
    required String number,
    required String holderName,
    required int expiryMonth,
    required int expiryYear,
    required String cvc,
    bool isDefault = true,
    bool use3dsApp = false,
  }) async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.addCardDirect),
        body: json.encode({
          'number': number.replaceAll(RegExp(r'\s+'), ''),
          'holder_name': holderName.trim(),
          'expiry_month': expiryMonth,
          'expiry_year': expiryYear,
          'cvc': cvc.trim(),
          'is_default': isDefault,
          'use_3ds_app': use3dsApp,
        }),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> deleteSavedCard(String token) async {
    try {
      final response = await ApiClient.delete(Uri.parse(ApiConstants.deleteCard(token)));
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> nuveiSubscribe({
    required int planId,
    int? savedCardId,
    String? cardToken,
    bool useFreeTrial = false,
    Map<String, dynamic>? billingInfo,
  }) async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.nuveiSubscribe),
        body: json.encode({
          'plan_id': planId,
          'saved_card_id': ?savedCardId,
          'card_token': ?cardToken,
          'use_free_trial': useFreeTrial,
          'billing_info': ?billingInfo,
        }),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> nuveiUpgradePlan({
    required int planId,
    required String timing,
    int? savedCardId,
    String? cardToken,
    Map<String, dynamic>? billingInfo,
  }) async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.nuveiUpgrade),
        body: json.encode({
          'plan_id': planId,
          'timing': timing,
          'saved_card_id': ?savedCardId,
          'card_token': ?cardToken,
          'billing_info': ?billingInfo,
        }),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> nuveiBuyCredits({
    required int packId,
    int? savedCardId,
    String? cardToken,
    Map<String, dynamic>? billingInfo,
  }) async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.nuveiBuyCredits),
        body: json.encode({
          'pack_id': packId,
          'saved_card_id': ?savedCardId,
          'card_token': ?cardToken,
          'billing_info': ?billingInfo,
        }),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> initNuveiLinkToPay({
    required String orderType,
    int? planId,
    int? packId,
    String upgradeTiming = 'now',
    Map<String, dynamic>? billingInfo,
  }) async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.nuveiLinkToPayInit),
        body: json.encode({
          'order_type': orderType,
          'plan_id': ?planId,
          'pack_id': ?packId,
          'upgrade_timing': upgradeTiming,
          'billing_info': ?billingInfo,
        }),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> verifyNuveiTransaction({
    required String transactionId,
    required String verifyType,
    required String value,
  }) async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiConstants.nuveiVerify),
        body: json.encode({
          'transaction_id': transactionId,
          'verify_type': verifyType,
          'value': value,
        }),
      );
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static Future<List<dynamic>> getPaymentTransactions() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.paymentTransactions));
      return _processListResponse(response);
    } catch (_) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> getTransactionStatus(String devReference) async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiConstants.paymentTxStatus(devReference)));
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
        final resp = await ApiClient.sendMultipart((tok) async {
          var req = http.MultipartRequest('POST', Uri.parse(ApiConstants.contactSupport));
          if (tok != null) req.headers['Authorization'] = 'Bearer $tok';
          req.fields['subject'] = subject;
          req.fields['user_email'] = email;
          req.fields['email'] = email;
          req.fields['message'] = message;
          req.fields['category'] = 'App User Support';
          req.files.add(await http.MultipartFile.fromPath('attachment', attachment.path));
          return req;
        });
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
                'user_email': email,
                'email': email,
                'message': message,
                'category': 'App User Support',
              };
        final response = await ApiClient.post(
          Uri.parse(uri),
          body: json.encode(body),
          authenticated: token != null,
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
      final response = await ApiClient.delete(Uri.parse(ApiConstants.deleteAccount));
      await SharedPrefsHelper.clearTokens();
      return _processResponse(response);
    } catch (e) {
      _handleException(e);
      rethrow;
    }
  }

  static void _handleException(dynamic e) {
    if (!e.toString().startsWith('Exception: ')) {
      throw Exception('No pudimos conectar con el servidor. Intenta nuevamente.');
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

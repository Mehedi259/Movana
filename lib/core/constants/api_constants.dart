class ApiConstants {
  static const String baseUrl = 'https://api.movana.ec';

  static String resolveMediaUrl(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    return raw.startsWith('/') ? '$baseUrl$raw' : '$baseUrl/$raw';
  }

  // Auth Endpoints
  static const String register = '$baseUrl/accounts/user/register/';
  static const String verifyOtp = '$baseUrl/accounts/user/verify-otp/';
  static const String resendOtp = '$baseUrl/accounts/user/resend-otp/';
  static const String login = '$baseUrl/accounts/user/login/';
  static const String forgetPassword = '$baseUrl/accounts/user/send-reset-password-email/';
  static const String resetPasswordOtp = '$baseUrl/accounts/user/reset-password-otp/';
  static const String resetNewPassword = '$baseUrl/accounts/user/set-new-password/';
  static const String profile = '$baseUrl/accounts/user/profile/';
  static const String changePassword = '$baseUrl/accounts/user/change-password/';
  static const String logout = '$baseUrl/accounts/user/logout/';
  static const String deleteAccount = '$baseUrl/accounts/user/delete-account/';
  static const String contactSupport = '$baseUrl/accounts/user/contact-admin/';
  static const String supportTickets = '$baseUrl/accounts/user/support-tickets/';

  // Subscription endpoints
  static const String subscriptionPlans = '$baseUrl/subscriptions/plans/';
  static const String creditPacks = '$baseUrl/subscriptions/credit-packs/';
  static const String subscribe = '$baseUrl/subscriptions/subscribe/';
  static const String upgradePlan = '$baseUrl/subscriptions/upgrade/';
  static const String buyCredits = '$baseUrl/subscriptions/buy-credits/';
  static const String cancelSubscription = '$baseUrl/subscriptions/cancel/';
  static const String mySubscription = '$baseUrl/subscriptions/my-subscription/';
  static const String creditStatus = '$baseUrl/subscriptions/credit-status/';
  static const String creditHistory = '$baseUrl/subscriptions/credit-history/';

  // Nuvei Ecuador (Paymentez) Payment Endpoints
  static const String nuveiConfig = '$baseUrl/payments/config/';
  static const String paymentCards = '$baseUrl/payments/cards/';
  static const String addCardDirect = '$baseUrl/payments/cards/add/';
  static const String saveCard = '$baseUrl/payments/cards/save/';
  static String deleteCard(String token) =>
      '$baseUrl/payments/cards/${Uri.encodeComponent(token)}/delete/';
  static const String nuveiSubscribe = '$baseUrl/payments/subscribe/';
  static const String nuveiUpgrade = '$baseUrl/payments/upgrade/';
  static const String nuveiBuyCredits = '$baseUrl/payments/buy-credits/';
  static const String nuveiLinkToPayInit = '$baseUrl/payments/link-to-pay/init/';
  static const String nuveiVerify = '$baseUrl/payments/verify/';
  static const String paymentTransactions = '$baseUrl/payments/transactions/';
  static String paymentTxStatus(String devRef) =>
      '$baseUrl/payments/transactions/$devRef/status/';

  // Bookings endpoints
  static const String bookClass = '$baseUrl/bookings/book/';
  static const String bookingsStatus = '$baseUrl/bookings/status/';
  static String bookingDetails(int id) => '$baseUrl/bookings/$id/';
  static String cancelBooking(int id) => '$baseUrl/bookings/$id/cancel/';

  // Home/Studio Endpoints
  static const String cities = '$baseUrl/studios/cities/';
  static const String categories = '$baseUrl/studios/categories/';
  static const String classes = '$baseUrl/studios/classes/explore/';
  static String classesSearch(String query) =>
      '$baseUrl/studios/classes/explore/?search=${Uri.encodeQueryComponent(query)}';
  static String classDetails(int id) => '$baseUrl/studios/classes/$id/';
  static String classReviews(int id) => '$baseUrl/studios/classes/$id/reviews/';
  static const String allStudios = '$baseUrl/studios/';
  static const String studios = '$baseUrl/studios/';
  static String nearbyStudios(double lat, double lng, double radiusKm) =>
      '$baseUrl/studios/nearby/?latitude=$lat&longitude=$lng&radius=$radiusKm';
  static String studioDetails(int id) => '$baseUrl/studios/$id/';

  // Favorites Endpoints
  static const String favoriteStudios = '$baseUrl/studios/favorites/';
  static const String favoriteClasses = '$baseUrl/studios/classes/favorites/';
  static String toggleFavoriteStudio(int id) => '$baseUrl/studios/$id/favorite/';
  static String toggleFavoriteClass(int id) => '$baseUrl/studios/classes/$id/favorite/';

  // JWT Refresh, Email Change & Ecuador SRI Billing Info
  static const String tokenRefresh = '$baseUrl/accounts/user/token/refresh/';
  static const String requestEmailChange = '$baseUrl/accounts/user/request-email-change/';
  static const String verifyEmailChange = '$baseUrl/accounts/user/verify-email-change/';
  static const String billingInfo = '$baseUrl/payments/billing-info/';
}

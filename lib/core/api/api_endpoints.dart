import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiEndpoints {
  static const String defaultBaseUrl = 'https://api.vastuarunsharma.com';

  /// Production API base. Falls back when `.env` is missing `BASE_URL`.
  static String get baseUrl {
    final fromEnv = dotenv.env['BASE_URL']?.trim();
    if (fromEnv != null && fromEnv.isNotEmpty) {
      return fromEnv.replaceAll(RegExp(r'/+$'), '');
    }
    return defaultBaseUrl;
  }

  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String me = '/auth/me';
  static const String forgotPassword = '/auth/forgot-password';
  static const String verifyResetOtp = '/auth/verify-reset-otp';
  static const String resetPassword = '/auth/reset-password';
  static const String logout = '/api/student/logout';
  static const String profile = '/api/student/profile';
  //Public API
  static const String publicCourses = '/api/public/courses';
  static String publiccourseDetails(String id) => '/api/public/courses/$id';

  // Courses (Student)
  static const String courses = '/api/student/courses';
  static const String enrolledCourses = '/api/student/enrolled-courses';
  static String courseDetails(String id) => '/api/student/courses/$id';
  static String courseCurriculum(String id) =>
      '/api/student/courses/$id/curriculum';

  // Live Classes
  static const String todayLiveClasses = '/api/student/live-classes/today';
  static const String upcomingLiveClasses =
      '/api/student/live-classes/upcoming';
  static String courseRecordings(String courseId) =>
      '/api/student/course/$courseId/recordings';

  // Notifications
  static const String deviceToken = '/api/student/device-token';

  // Progress
  static const String updateProgress = '/api/student/progress/update';

  // Lectures
  static String lectureStreamUrl(String lectureId) =>
      '/api/student/lectures/$lectureId/stream-url';

  // Payments
  static const String courseOrder = '/api/payments/course/order';
  static const String courseVerify = '/api/payments/course/verify';
  static String studentCoursePayments(String courseId) =>
      '/api/payments/course/$courseId/my-payments';
  static String courseInstallment(String paymentId) =>
      '/api/payments/course/installment/$paymentId';
  /// Plan alias — body: `{ paymentId }`
  static const String installmentOrder = '/api/payments/installment/order';
  static String coursePaymentPlan(String courseId) =>
      '/api/payments/course/plan/$courseId';
  static String paymentPlan(String courseId) => '/api/payments/plan/$courseId';
  static const String remediesOrder = '/api/payments/remidies/order';
  static const String remediesVerify = '/api/payments/remidies/verify';
  static const String freeEnroll = '/api/payments/free-enroll';
  static const String createPayment = '/api/payments/create';
  static const String verifyPayment = '/api/payments/verify';
  static String paymentStatus(String transactionId) =>
      '/api/payments/status/$transactionId';
  static const String paymentHistory = '/api/payments/history';
  static const String payuHash = '/api/payments/payu/hash';
  static String payuStatus(String txnid) => '/api/payments/payu/status/$txnid';
  static const String authRefresh = '/auth/refresh';

  // Remidies public catalog (no auth)
  static const String remidiesCategories = '/api/public/remidies/categories';
  static const String remidiesProductsAll = '/api/public/remidies/products/all';
  static const String remidiesProducts = '/api/public/remidies/products';
  static String remidiesProduct(String id) =>
      '/api/public/remidies/products/$id';

  // Remidies cart / orders (Bearer required)
  static const String remidiesCart = '/api/student/remidies/cart';
  static const String remidiesOrders = '/api/student/remidies/orders';
  static String remidiesCartItem(String productId) =>
      '/api/student/remidies/cart/$productId';

  // Remidies Coupons & Checkout (Student)
  static const String remidiesCoupons = '/api/student/remidies/coupons';
  static const String remidiesValidateCoupon =
      '/api/student/remidies/coupons/validate';
  static const String remidiesCheckout = '/api/student/remidies/checkout';

  // Google Wallet order receipts
  static const String walletPasses = '/api/wallet/passes';
  static String walletPass(String id) => '/api/wallet/passes/$id';
  static String walletPassForOrder(String orderId) =>
      '/api/wallet/orders/$orderId';
  static String walletIssueForOrder(String orderId) =>
      '/api/wallet/orders/$orderId/google-wallet';
  static String walletRefreshPass(String id) =>
      '/api/wallet/passes/$id/google-wallet/refresh';

  // Admin Remidies
  static const String adminRemidiesCoupons = '/api/admin/remidies/coupons';
  static String adminRemidiesCoupon(String id) =>
      '/api/admin/remidies/coupons/$id';
  static const String adminRemidiesBulkTiers = '/api/admin/remidies/bulk-tiers';
  static String adminRemidiesBulkTier(String id) =>
      '/api/admin/remidies/bulk-tiers/$id';
}

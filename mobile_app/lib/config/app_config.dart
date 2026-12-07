/// Central configuration for free-tier integrations.
/// Replace the demo placeholders with your own free keys before production/demo.
class AppConfig {
  AppConfig._();

  /// Razorpay Test Mode key (starts with rzp_test_).
  /// Leave as placeholder to use the built-in interactive Razorpay Test Mode sheet,
  /// or paste your real rzp_test_... key from dashboard.razorpay.com to launch the native SDK.
  static const String razorpayTestKey = 'rzp_test_AquaCareDemo01';

  static bool get hasRealRazorpayKey =>
      razorpayTestKey.startsWith('rzp_test_') &&
      razorpayTestKey != 'rzp_test_AquaCareDemo01';

  /// EmailJS free REST credentials (https://www.emailjs.com/)
  static const String emailJsServiceId = '';
  static const String emailJsTemplateId = '';
  static const String emailJsPublicKey = '';

  static bool get hasEmailJsConfig =>
      emailJsServiceId.isNotEmpty &&
      emailJsTemplateId.isNotEmpty &&
      emailJsPublicKey.isNotEmpty;

  /// TextBee free SMS gateway credentials (https://textbee.dev/)
  static const String textBeeDeviceId = '';
  static const String textBeeApiKey = '';

  static bool get hasTextBeeConfig =>
      textBeeDeviceId.isNotEmpty && textBeeApiKey.isNotEmpty;

  /// OpenStreetMap tile & Nominatim endpoints (100% free, no credit card required)
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String osmUserAgent = 'com.aquacare.mobile_app';
}

import 'razorpay_models.dart';

Future<RazorpayResult> openRazorpayWebCheckout({
  required String key,
  required int amountPaise,
  required String name,
  required String description,
  required String customerName,
  required String customerEmail,
  required String customerPhone,
}) async {
  return const RazorpayResult(
    success: false,
    paymentId: '',
    methodLabel: 'Razorpay Web',
    errorMessage: 'Web checkout is only available in browser builds.',
  );
}

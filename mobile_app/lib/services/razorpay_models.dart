class RazorpayResult {
  final bool success;
  final String paymentId;
  final String methodLabel;
  final String? errorMessage;

  const RazorpayResult({
    required this.success,
    required this.paymentId,
    required this.methodLabel,
    this.errorMessage,
  });
}

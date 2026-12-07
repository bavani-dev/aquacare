import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'razorpay_models.dart';

@JS('Razorpay')
extension type _RazorpayJs._(JSObject _) implements JSObject {
  external factory _RazorpayJs(JSObject options);
  external void open();
}

Future<RazorpayResult> openRazorpayWebCheckout({
  required String key,
  required int amountPaise,
  required String name,
  required String description,
  required String customerName,
  required String customerEmail,
  required String customerPhone,
}) {
  final completer = Completer<RazorpayResult>();

  try {
    final razorpayConstructor = globalContext['Razorpay'];
    if (razorpayConstructor == null || razorpayConstructor.isUndefinedOrNull) {
      return Future.value(
        const RazorpayResult(
          success: false,
          paymentId: '',
          methodLabel: 'Razorpay Web',
          errorMessage:
              'Razorpay checkout.js is not loaded. Check internet connection or web/index.html.',
        ),
      );
    }

    final options = <String, Object?>{
      'key': key,
      'amount': amountPaise,
      'currency': 'INR',
      'name': name,
      'description': description,
      'prefill': {
        'name': customerName,
        'email': customerEmail,
        'contact': customerPhone,
      },
      'theme': {'color': '#0E3F53'},
    }.jsify()! as JSObject;

    options['handler'] = ((JSObject response) {
      final pid = response['razorpay_payment_id'];
      final paymentId = (pid != null && pid.isA<JSString>())
          ? (pid as JSString).toDart
          : 'pay_web_${DateTime.now().millisecondsSinceEpoch}';
      if (!completer.isCompleted) {
        completer.complete(
          RazorpayResult(
            success: true,
            paymentId: paymentId,
            methodLabel: 'Razorpay Web Test Checkout',
          ),
        );
      }
    }).toJS;

    final modal = JSObject();
    modal['ondismiss'] = (() {
      if (!completer.isCompleted) {
        completer.complete(
          const RazorpayResult(
            success: false,
            paymentId: '',
            methodLabel: 'Razorpay Web',
            errorMessage: 'Payment popup closed before completion.',
          ),
        );
      }
    }).toJS;
    options['modal'] = modal;

    final rzp = _RazorpayJs(options);
    rzp.open();
  } catch (e) {
    if (!completer.isCompleted) {
      completer.complete(
        RazorpayResult(
          success: false,
          paymentId: '',
          methodLabel: 'Razorpay Web',
          errorMessage: 'Razorpay Web error: $e',
        ),
      );
    }
  }

  return completer.future;
}

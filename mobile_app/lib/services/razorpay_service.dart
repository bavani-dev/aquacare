import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../config/app_config.dart';
import 'razorpay_models.dart';
import 'razorpay_stub.dart' if (dart.library.js_interop) 'razorpay_web.dart';

export 'razorpay_models.dart';

class RazorpayService {
  static String _sanitizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10 && !RegExp(r'^0+$').hasMatch(digits)) {
      return digits.substring(digits.length - 10);
    }
    return '9876543210';
  }

  Future<RazorpayResult> startTestCheckout({
    required BuildContext context,
    required double amountInRupees,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required String description,
  }) async {
    final cleanPhone = _sanitizePhone(customerPhone);

    if (AppConfig.hasRealRazorpayKey) {
      return _launchRealRazorpay(
        key: AppConfig.razorpayTestKey,
        amountInRupees: amountInRupees,
        customerName: customerName,
        customerEmail: customerEmail,
        customerPhone: cleanPhone,
        description: description,
      );
    }

    return _openTestModeSheet(
      context: context,
      amountInRupees: amountInRupees,
      customerName: customerName,
      customerEmail: customerEmail,
      customerPhone: cleanPhone,
      description: description,
    );
  }

  Future<RazorpayResult> _launchRealRazorpay({
    required String key,
    required double amountInRupees,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required String description,
  }) async {
    final amountPaise = (amountInRupees * 100).round();
    if (kIsWeb) {
      return openRazorpayWebCheckout(
        key: key,
        amountPaise: amountPaise,
        name: 'AquaCare Water Solutions',
        description: description,
        customerName: customerName,
        customerEmail: customerEmail,
        customerPhone: customerPhone,
      );
    }
    return _openNativeAndroidSdk(
      key: key,
      amountPaise: amountPaise,
      customerName: customerName,
      customerEmail: customerEmail,
      customerPhone: customerPhone,
      description: description,
    );
  }

  Future<RazorpayResult> _openNativeAndroidSdk({
    required String key,
    required int amountPaise,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required String description,
  }) {
    final completer = Completer<RazorpayResult>();
    final razorpay = Razorpay();

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse res) {
      razorpay.clear();
      if (!completer.isCompleted) {
        completer.complete(
          RazorpayResult(
            success: true,
            paymentId:
                res.paymentId ?? 'pay_test_${DateTime.now().millisecondsSinceEpoch}',
            methodLabel: 'Razorpay Test SDK',
          ),
        );
      }
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse res) {
      razorpay.clear();
      if (!completer.isCompleted) {
        completer.complete(
          RazorpayResult(
            success: false,
            paymentId: '',
            methodLabel: 'Razorpay Test SDK',
            errorMessage: res.message ?? 'Payment cancelled or failed',
          ),
        );
      }
    });

    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse res) {
      razorpay.clear();
      if (!completer.isCompleted) {
        completer.complete(
          RazorpayResult(
            success: true,
            paymentId: 'pay_wallet_${DateTime.now().millisecondsSinceEpoch}',
            methodLabel: res.walletName ?? 'Razorpay Wallet',
          ),
        );
      }
    });

    try {
      razorpay.open({
        'key': key,
        'amount': amountPaise,
        'name': 'AquaCare Water Solutions',
        'description': description,
        'prefill': {
          'contact': customerPhone,
          'email': customerEmail,
          'name': customerName,
        },
        'theme': {'color': '#0E3F53'},
      });
    } catch (e) {
      razorpay.clear();
      if (!completer.isCompleted) {
        completer.complete(
          RazorpayResult(
            success: false,
            paymentId: '',
            methodLabel: 'Razorpay Test SDK',
            errorMessage: 'Failed to open Razorpay: $e',
          ),
        );
      }
    }

    return completer.future;
  }

  Future<RazorpayResult> _openTestModeSheet({
    required BuildContext context,
    required double amountInRupees,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required String description,
  }) async {
    String selectedMethod = 'Test Card (Visa 4111 •••• 1111)';
    final customKeyCtrl = TextEditingController();
    bool showLiveKeyInput = false;

    final result = await showModalBottomSheet<RazorpayResult>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final methods = [
            ('Test Card (Visa 4111 •••• 1111)', Icons.credit_card),
            ('Test UPI (success@razorpay)', Icons.qr_code_2),
            ('Test Netbanking (HDFC / SBI)', Icons.account_balance),
          ];

          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                20 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF072654),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.security, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Razorpay Test Mode',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'AquaCare · ${AppConfig.razorpayTestKey}',
                              style: Theme.of(ctx).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade700,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'TEST',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                customerEmail,
                                style: Theme.of(ctx).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '₹${amountInRupees.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Select Test Payment Instrument',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  ...methods.map((item) {
                    final label = item.$1;
                    final icon = item.$2;
                    final isSelected = selectedMethod == label;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSelected
                              ? Theme.of(ctx).colorScheme.primary
                              : Theme.of(ctx).dividerColor,
                          width: isSelected ? 1.8 : 1,
                        ),
                      ),
                      child: ListTile(
                        dense: true,
                        leading: Icon(icon),
                        title: Text(label),
                        trailing: Icon(
                          isSelected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: isSelected
                              ? Theme.of(ctx).colorScheme.primary
                              : null,
                        ),
                        onTap: () => setSheetState(() => selectedMethod = label),
                      ),
                    );
                  }),
                  TextButton.icon(
                    onPressed: () =>
                        setSheetState(() => showLiveKeyInput = !showLiveKeyInput),
                    icon: const Icon(Icons.key, size: 16),
                    label: Text(
                      showLiveKeyInput
                          ? 'Hide live rzp_test_ key input'
                          : 'Use your own rzp_test_ key (Live Razorpay popup)',
                    ),
                  ),
                  if (showLiveKeyInput) ...[
                    TextField(
                      controller: customKeyCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Razorpay Test Key (rzp_test_...)',
                        hintText: 'rzp_test_1DP5mmOlF5G5ag',
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: () async {
                        final key = customKeyCtrl.text.trim();
                        if (!key.startsWith('rzp_test_')) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('Key must start with rzp_test_'),
                            ),
                          );
                          return;
                        }
                        final res = await _launchRealRazorpay(
                          key: key,
                          amountInRupees: amountInRupees,
                          customerName: customerName,
                          customerEmail: customerEmail,
                          customerPhone: customerPhone,
                          description: description,
                        );
                        if (sheetCtx.mounted) {
                          Navigator.pop(sheetCtx, res);
                        }
                      },
                      child: const Text('Launch Official Razorpay Popup'),
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(
                            sheetCtx,
                            const RazorpayResult(
                              success: false,
                              paymentId: '',
                              methodLabel: 'Razorpay Test',
                              errorMessage: 'Payment cancelled by user',
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: () {
                            final ts = DateTime.now().millisecondsSinceEpoch.toString();
                            final testPayId = 'pay_test_${ts.substring(ts.length - 8)}';
                            Navigator.pop(
                              sheetCtx,
                              RazorpayResult(
                                success: true,
                                paymentId: testPayId,
                                methodLabel: 'Razorpay ($selectedMethod)',
                              ),
                            );
                          },
                          icon: const Icon(Icons.lock),
                          label: Text('Pay ₹${amountInRupees.toStringAsFixed(0)}'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    customKeyCtrl.dispose();
    return result ??
        const RazorpayResult(
          success: false,
          paymentId: '',
          methodLabel: 'Razorpay Test',
          errorMessage: 'Checkout dismissed',
        );
  }
}

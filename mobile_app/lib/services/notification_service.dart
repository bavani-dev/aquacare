import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'firestore_service.dart';

class DispatchReceipt {
  final bool emailSent;
  final bool smsSent;
  final String summary;

  const DispatchReceipt({
    required this.emailSent,
    required this.smsSent,
    required this.summary,
  });
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  final Set<String> _shownIds = {};

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'aquacare_alerts',
    'AquaCare Order & Service Alerts',
    description: 'Order confirmations, dealer approvals, and service updates',
    importance: Importance.high,
  );

  Future<void> init({String? userId}) async {
    if (_initialized) {
      if (userId != null) {
        await _syncFcmToken(userId);
      }
      return;
    }

    if (!kIsWeb) {
      try {
        const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
        const initSettings = InitializationSettings(android: androidInit);
        await _local.initialize(initSettings);

        final androidPlugin = _local
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(_channel);
        await androidPlugin?.requestNotificationsPermission();
      } catch (e) {
        debugPrint('Local notifications init skipped: $e');
      }
    }

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notification = message.notification;
        if (notification != null) {
          showLocalAlert(
            title: notification.title ?? 'AquaCare Alert',
            body: notification.body ?? '',
          );
        }
      });
      if (userId != null) {
        await _syncFcmToken(userId);
      }
    } catch (e) {
      debugPrint('FCM setup skipped: $e');
    }

    _initialized = true;
  }

  Future<void> _syncFcmToken(String userId) async {
    if (kIsWeb) return;
    try {
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await FirestoreService().saveFcmToken(userId, token);
      }
    } catch (_) {}
  }

  Future<void> showLocalAlert({
    String? uniqueKey,
    required String title,
    required String body,
  }) async {
    if (uniqueKey != null) {
      if (_shownIds.contains(uniqueKey)) return;
      _shownIds.add(uniqueKey);
    }
    if (kIsWeb) return;

    try {
      await _local.show(
        DateTime.now().millisecondsSinceEpoch % 100000,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Local notification failed: $e');
    }
  }

  /// Dispatches EmailJS email + TextBee SMS + local push confirmation
  Future<DispatchReceipt> sendOrderNotifications({
    required String orderId,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required double amount,
    required String productSummary,
    required String paymentId,
  }) async {
    await showLocalAlert(
      uniqueKey: 'order_$orderId',
      title: 'Order Placed · ₹${amount.toStringAsFixed(0)}',
      body: '$productSummary (ID: ${orderId.substring(0, 8)})',
    );

    bool emailOk = false;
    bool smsOk = false;

    if (AppConfig.hasEmailJsConfig && customerEmail.isNotEmpty) {
      try {
        final res = await http.post(
          Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'service_id': AppConfig.emailJsServiceId,
            'template_id': AppConfig.emailJsTemplateId,
            'user_id': AppConfig.emailJsPublicKey,
            'template_params': {
              'to_name': customerName,
              'to_email': customerEmail,
              'order_id': orderId,
              'product_name': productSummary,
              'amount': '₹${amount.toStringAsFixed(2)}',
              'payment_id': paymentId,
            },
          }),
        );
        emailOk = res.statusCode >= 200 && res.statusCode < 300;
      } catch (e) {
        debugPrint('EmailJS error: $e');
      }
    }

    if (AppConfig.hasTextBeeConfig && customerPhone.trim().length >= 10) {
      try {
        final phone = customerPhone.trim().startsWith('+')
            ? customerPhone.trim()
            : '+91${customerPhone.trim()}';
        final res = await http.post(
          Uri.parse(
            'https://api.textbee.dev/api/v1/gateway/devices/${AppConfig.textBeeDeviceId}/send-sms',
          ),
          headers: {
            'Content-Type': 'application/json',
            'x-api-key': AppConfig.textBeeApiKey,
          },
          body: jsonEncode({
            'recipients': [phone],
            'message':
                'AquaCare: Order ${orderId.substring(0, 8)} confirmed for ₹${amount.toStringAsFixed(0)}. Payment: $paymentId',
          }),
        );
        smsOk = res.statusCode >= 200 && res.statusCode < 300;
      } catch (e) {
        debugPrint('TextBee SMS error: $e');
      }
    }

    final emailNote = emailOk
        ? 'EmailJS sent'
        : (AppConfig.hasEmailJsConfig ? 'Email failed' : 'EmailJS ready (configure key)');
    final smsNote = smsOk
        ? 'TextBee SMS sent'
        : (AppConfig.hasTextBeeConfig ? 'SMS failed' : 'TextBee ready (configure key)');

    return DispatchReceipt(
      emailSent: emailOk,
      smsSent: smsOk,
      summary: 'Push Alert delivered · $emailNote · $smsNote',
    );
  }
}

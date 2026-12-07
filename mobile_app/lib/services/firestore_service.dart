import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/product_catalog.dart';
import '../models/app_notification.dart';
import '../models/order_model.dart';
import '../models/product.dart';
import '../models/service_request.dart';
import '../models/user_profile.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<UserProfile> streamUserProfile(String uid, String fallbackEmail) {
    return _db.collection('users').doc(uid).snapshots().asyncMap((userSnap) async {
      final data = userSnap.data() ?? {};
      var profile = UserProfile.fromMap(uid, {
        ...data,
        'email': data['email'] ?? fallbackEmail,
      });

      if (profile.isDealer) {
        try {
          final dealerSnap = await _db.collection('dealers').doc(uid).get();
          if (dealerSnap.exists) {
            final dealerStatus =
                (dealerSnap.data()?['status'] as String?) ?? profile.dealerStatus;
            profile = UserProfile(
              uid: profile.uid,
              name: profile.name,
              email: profile.email,
              phone: profile.phone,
              role: profile.role,
              dealerStatus: dealerStatus,
              businessName: (dealerSnap.data()?['businessName'] as String?) ??
                  profile.businessName,
              city: (dealerSnap.data()?['city'] as String?) ?? profile.city,
              gstNumber: (dealerSnap.data()?['gstNumber'] as String?) ??
                  profile.gstNumber,
              address: profile.address,
              lat: profile.lat,
              lng: profile.lng,
              referralCode: profile.referralCode,
              referralCredits: profile.referralCredits,
            );
          }
        } catch (_) {}
      }
      return profile;
    });
  }

  /// Watches dealer application directly so approval unlocks immediately.
  Stream<String> streamDealerStatus(String uid) {
    return _db.collection('dealers').doc(uid).snapshots().map((snap) {
      if (!snap.exists) return 'Pending';
      return (snap.data()?['status'] as String?) ?? 'Pending';
    });
  }

  /// Streams 52+ products, merging live Firestore updates over built-in catalog.
  Stream<List<Product>> streamProducts() {
    return _db.collection('products').snapshots().map((snap) {
      if (snap.docs.isEmpty) {
        return defaultProductCatalog;
      }
      final byId = <String, Product>{
        for (final p in defaultProductCatalog) p.id: p,
      };
      for (final doc in snap.docs) {
        final remote = Product.fromMap(doc.id, doc.data());
        byId[doc.id] = remote;
      }
      final list = byId.values.toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      return list;
    });
  }

  /// Streams user orders without requiring a composite Firestore index.
  Stream<List<OrderModel>> streamUserOrders(String uid) {
    return _db
        .collection('orders')
        .where('customerId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(OrderModel.fromDoc).toList();
      list.sort((a, b) {
        final da = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final db = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return db.compareTo(da);
      });
      return list;
    });
  }

  /// Streams user service bookings without requiring a composite index.
  Stream<List<ServiceRequestModel>> streamUserServices(String uid) {
    return _db
        .collection('service_requests')
        .where('customerId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(ServiceRequestModel.fromDoc).toList();
      list.sort((a, b) {
        final da = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final db = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return db.compareTo(da);
      });
      return list;
    });
  }

  /// Streams user notifications without requiring a composite index.
  Stream<List<AppNotification>> streamNotifications(String uid) {
    return _db
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(AppNotification.fromDoc).toList();
      list.sort((a, b) {
        final da = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final db = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return db.compareTo(da);
      });
      return list;
    });
  }

  Future<String> placeOrder({
    required UserProfile user,
    required List<OrderLineItem> items,
    required double totalAmount,
    required String paymentId,
    required String paymentMethod,
    required String deliveryAddress,
    double? lat,
    double? lng,
    required String contactPhone,
  }) async {
    final firstProduct = items.length == 1
        ? '${items.first.name} (×${items.first.quantity})'
        : '${items.first.name} + ${items.length - 1} more';
    final isDealerOrder = user.isApprovedDealer;
    final dateStr = DateTime.now().toIso8601String().split('T').first;

    final docRef = await _db.collection('orders').add({
      'customer': user.isApprovedDealer && user.businessName.isNotEmpty
          ? user.businessName
          : user.name,
      'customerName': user.name,
      'customerId': user.uid,
      'customerEmail': user.email,
      'customerPhone': contactPhone,
      'product': firstProduct,
      'productName': firstProduct,
      'items': items.map((e) => e.toMap()).toList(),
      'amount': totalAmount,
      'total': totalAmount,
      'date': dateStr,
      'status': 'Pending',
      'orderType': isDealerOrder ? 'Dealer' : 'Customer',
      'isBulkOrder': isDealerOrder,
      'paymentId': paymentId,
      'paymentMethod': paymentMethod,
      'deliveryAddress': deliveryAddress,
      'address': deliveryAddress,
      'lat': lat,
      'lng': lng,
      'createdAt': FieldValue.serverTimestamp(),
    });

    try {
      await _db.collection('notifications').add({
        'userId': user.uid,
        'title': isDealerOrder ? 'Bulk Order Placed' : 'Order Confirmed',
        'body':
            'Order ${docRef.id.substring(0, 8)} for ₹${totalAmount.toStringAsFixed(0)} ($paymentId) received.',
        'type': 'order',
        'referenceId': docRef.id,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}

    return docRef.id;
  }

  Future<String> bookService({
    required UserProfile user,
    required String serviceType,
    required String productName,
    required String phone,
    required String address,
    required String preferredDate,
    String notes = '',
  }) async {
    final docRef = await _db.collection('service_requests').add({
      'customerId': user.uid,
      'customer': user.name,
      'customerName': user.name,
      'phone': phone,
      'service': serviceType,
      'productName': productName,
      'address': address,
      'preferredDate': preferredDate,
      'date': preferredDate,
      'notes': notes,
      'status': 'Pending',
      'technician': '',
      'createdAt': FieldValue.serverTimestamp(),
    });

    try {
      await _db.collection('notifications').add({
        'userId': user.uid,
        'title': 'Service Request Booked',
        'body': '$serviceType scheduled request for $preferredDate submitted.',
        'type': 'service',
        'referenceId': docRef.id,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}

    return docRef.id;
  }

  Future<void> updateSavedAddress({
    required String uid,
    required String address,
    double? lat,
    double? lng,
    String? phone,
  }) async {
    await _db.collection('users').doc(uid).set({
      'address': address,
      'lat': ?lat,
      'lng': ?lng,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveFcmToken(String uid, String token) async {
    await _db.collection('users').doc(uid).set({
      'fcmToken': token,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _db
        .collection('notifications')
        .doc(notificationId)
        .update({'read': true});
  }
}

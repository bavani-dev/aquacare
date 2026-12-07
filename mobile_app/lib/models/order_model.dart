import 'package:cloud_firestore/cloud_firestore.dart';

class OrderLineItem {
  final String name;
  final String category;
  final double unitPrice;
  final int quantity;
  final double subtotal;

  const OrderLineItem({
    required this.name,
    required this.category,
    required this.unitPrice,
    required this.quantity,
    required this.subtotal,
  });

  factory OrderLineItem.fromMap(Map<String, dynamic> map) {
    return OrderLineItem(
      name: (map['name'] as String?) ?? 'Product',
      category: (map['category'] as String?) ?? '',
      unitPrice: (map['price'] as num?)?.toDouble() ?? 0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'price': unitPrice,
        'quantity': quantity,
        'subtotal': subtotal,
      };
}

class OrderModel {
  final String id;
  final String customerId;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String productSummary;
  final List<OrderLineItem> items;
  final double amount;
  final String status;
  final String orderType;
  final bool isBulkOrder;
  final String paymentId;
  final String paymentMethod;
  final String deliveryAddress;
  final double? lat;
  final double? lng;
  final String date;
  final DateTime? createdAt;

  const OrderModel({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    required this.productSummary,
    required this.items,
    required this.amount,
    required this.status,
    required this.orderType,
    required this.isBulkOrder,
    required this.paymentId,
    required this.paymentMethod,
    required this.deliveryAddress,
    this.lat,
    this.lng,
    required this.date,
    this.createdAt,
  });

  factory OrderModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawItems = (data['items'] as List?) ?? [];
    final ts = data['createdAt'];
    DateTime? parsedDate;
    if (ts is Timestamp) parsedDate = ts.toDate();

    return OrderModel(
      id: doc.id,
      customerId: (data['customerId'] as String?) ?? '',
      customerName:
          (data['customerName'] as String?) ?? (data['customer'] as String?) ?? 'Customer',
      customerEmail: (data['customerEmail'] as String?) ?? '',
      customerPhone: (data['customerPhone'] as String?) ?? '',
      productSummary:
          (data['productName'] as String?) ?? (data['product'] as String?) ?? 'Order',
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(OrderLineItem.fromMap)
          .toList(),
      amount: (data['amount'] as num?)?.toDouble() ??
          (data['total'] as num?)?.toDouble() ??
          0,
      status: (data['status'] as String?) ?? 'Pending',
      orderType: (data['orderType'] as String?) ?? 'Customer',
      isBulkOrder: (data['isBulkOrder'] as bool?) ??
          ((data['orderType'] as String?) == 'Dealer'),
      paymentId: (data['paymentId'] as String?) ?? '',
      paymentMethod: (data['paymentMethod'] as String?) ?? 'Razorpay Test',
      deliveryAddress:
          (data['deliveryAddress'] as String?) ?? (data['address'] as String?) ?? '',
      lat: (data['lat'] as num?)?.toDouble(),
      lng: (data['lng'] as num?)?.toDouble(),
      date: (data['date'] as String?) ?? '',
      createdAt: parsedDate,
    );
  }
}

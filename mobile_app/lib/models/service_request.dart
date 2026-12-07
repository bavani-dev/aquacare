import 'package:cloud_firestore/cloud_firestore.dart';

class ServiceRequestModel {
  final String id;
  final String customerId;
  final String customerName;
  final String phone;
  final String service;
  final String productName;
  final String address;
  final String preferredDate;
  final String status;
  final String technician;
  final String notes;
  final DateTime? createdAt;

  const ServiceRequestModel({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.phone,
    required this.service,
    required this.productName,
    required this.address,
    required this.preferredDate,
    required this.status,
    this.technician = '',
    this.notes = '',
    this.createdAt,
  });

  factory ServiceRequestModel.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final ts = data['createdAt'];
    return ServiceRequestModel(
      id: doc.id,
      customerId: (data['customerId'] as String?) ?? '',
      customerName:
          (data['customerName'] as String?) ?? (data['customer'] as String?) ?? 'Customer',
      phone: (data['phone'] as String?) ?? '',
      service:
          (data['service'] as String?) ?? (data['issue'] as String?) ?? 'RO Service',
      productName: (data['productName'] as String?) ?? 'AquaPure Unit',
      address: (data['address'] as String?) ?? '',
      preferredDate: (data['preferredDate'] as String?) ??
          (data['date'] as String?) ??
          '',
      status: (data['status'] as String?) ?? 'Pending',
      technician: (data['technician'] as String?) ?? '',
      notes: (data['notes'] as String?) ?? '',
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

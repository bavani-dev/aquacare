import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String type;
  final String referenceId;
  final bool read;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.referenceId,
    required this.read,
    this.createdAt,
  });

  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final ts = data['createdAt'];
    return AppNotification(
      id: doc.id,
      userId: (data['userId'] as String?) ?? '',
      title: (data['title'] as String?) ?? 'AquaCare Alert',
      body: (data['body'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'system',
      referenceId: (data['referenceId'] as String?) ?? '',
      read: (data['read'] as bool?) ?? false,
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

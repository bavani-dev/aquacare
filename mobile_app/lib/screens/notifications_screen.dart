import 'package:flutter/material.dart';

import '../models/app_notification.dart';
import '../services/firestore_service.dart';

class NotificationsScreen extends StatelessWidget {
  final String userId;

  const NotificationsScreen({super.key, required this.userId});

  IconData _iconFor(String type) {
    switch (type) {
      case 'order':
        return Icons.local_shipping_outlined;
      case 'dealer':
        return Icons.verified_user_outlined;
      case 'service':
        return Icons.build_circle_outlined;
      default:
        return Icons.notifications_active_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();
    return StreamBuilder<List<AppNotification>>(
      stream: fs.streamNotifications(userId),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snap.data ?? [];
        if (items.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.notifications_none, size: 64, color: Colors.grey),
                SizedBox(height: 10),
                Text('No notifications yet'),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
          itemCount: items.length,
          itemBuilder: (ctx, i) {
            final n = items[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              color: n.read
                  ? null
                  : Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.35),
              child: ListTile(
                leading: CircleAvatar(
                  child: Icon(_iconFor(n.type)),
                ),
                title: Text(
                  n.title,
                  style: TextStyle(
                    fontWeight: n.read ? FontWeight.w500 : FontWeight.bold,
                  ),
                ),
                subtitle: Text(n.body),
                trailing: n.read
                    ? null
                    : IconButton(
                        tooltip: 'Mark as read',
                        onPressed: () => fs.markNotificationRead(n.id),
                        icon: const Icon(Icons.done_all, size: 18),
                      ),
                onTap: () {
                  if (!n.read) fs.markNotificationRead(n.id);
                },
              ),
            );
          },
        );
      },
    );
  }
}

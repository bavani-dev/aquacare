import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';

class DealerPendingScreen extends StatelessWidget {
  final UserProfile profile;
  final String liveStatus;

  const DealerPendingScreen({
    super.key,
    required this.profile,
    required this.liveStatus,
  });

  @override
  Widget build(BuildContext context) {
    final isRejected = liveStatus == 'Rejected';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dealer Verification'),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            onPressed: () => AuthService().signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isRejected ? Icons.cancel_outlined : Icons.hourglass_top_rounded,
                      size: 64,
                      color: isRejected ? Colors.red : Colors.orange,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isRejected
                          ? 'Dealer Application Rejected'
                          : 'Waiting for Admin Approval',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isRejected
                          ? 'Your dealer application for ${profile.businessName.isNotEmpty ? profile.businessName : profile.name} was not approved. Please contact AquaCare support.'
                          : 'Hi ${profile.name}, your B2B dealer account (${profile.businessName.isNotEmpty ? profile.businessName : profile.city}) is synced live with the AquaCare Admin Panel.\n\nAs soon as Admin clicks "Approve", this screen automatically unlocks wholesale pricing & bulk ordering!',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    Chip(
                      avatar: Icon(
                        Icons.circle,
                        size: 12,
                        color: isRejected ? Colors.red : Colors.orange,
                      ),
                      label: Text('Live Firestore Status: $liveStatus'),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () => AuthService().signOut(),
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign Out / Switch Account'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

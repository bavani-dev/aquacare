import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import 'map_picker_screen.dart';

class ProfileScreen extends StatelessWidget {
  final UserProfile profile;
  final ThemeController themeController;

  const ProfileScreen({
    super.key,
    required this.profile,
    required this.themeController,
  });

  @override
  Widget build(BuildContext context) {
    final isDealer = profile.isApprovedDealer;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: isDealer ? Colors.teal : AppTheme.primaryNavy,
                  child: Text(
                    profile.name.isNotEmpty
                        ? profile.name[0].toUpperCase()
                        : 'A',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.name,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(profile.email,
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: Icon(
                          isDealer ? Icons.verified : Icons.person,
                          size: 16,
                        ),
                        label: Text(
                          isDealer
                              ? 'Approved B2B Dealer'
                              : profile.isDealer
                                  ? 'Dealer (${profile.dealerStatus})'
                                  : 'Customer Account',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: Icon(
                  themeController.isDark ? Icons.dark_mode : Icons.light_mode,
                ),
                title: const Text('Dark Mode'),
                subtitle: const Text('Switch between light & dark themes'),
                value: themeController.isDark,
                onChanged: (_) => themeController.toggle(),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: const Text('Saved Delivery Address'),
                subtitle: Text(
                  profile.address.isNotEmpty
                      ? profile.address
                      : 'Tap to pin your address on OpenStreetMap',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.map_outlined),
                onTap: () async {
                  final res = await Navigator.push<MapPickerResult>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MapPickerScreen(
                        initialAddress: profile.address,
                      ),
                    ),
                  );
                  if (res != null) {
                    await FirestoreService().updateSavedAddress(
                      uid: profile.uid,
                      address: res.address,
                      lat: res.coordinates.latitude,
                      lng: res.coordinates.longitude,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Delivery address saved!')),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.card_giftcard, color: Colors.teal),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Refer & Earn ₹250 Credit',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text('Credits: ₹${profile.referralCredits}'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Share your unique AquaCare referral code with friends or dealers. They get ₹250 welcome credit on signup!',
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.teal.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          profile.referralCode,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: profile.referralCode),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Referral code ${profile.referralCode} copied!',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('Copy'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => AuthService().signOut(),
          icon: const Icon(Icons.logout, color: Colors.red),
          label: const Text('Sign Out', style: TextStyle(color: Colors.red)),
        ),
      ],
    );
  }
}

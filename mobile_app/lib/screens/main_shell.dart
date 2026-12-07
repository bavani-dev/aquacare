import 'dart:async';

import 'package:flutter/material.dart';

import '../data/product_catalog.dart';
import '../models/app_notification.dart';
import '../models/product.dart';
import '../models/user_profile.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import 'cart_checkout_screen.dart';
import 'catalog_screen.dart';
import 'dealer_pending_screen.dart';
import 'notifications_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import 'service_booking_screen.dart';

class MainShell extends StatefulWidget {
  final String userId;
  final String fallbackEmail;
  final ThemeController themeController;

  const MainShell({
    super.key,
    required this.userId,
    required this.fallbackEmail,
    required this.themeController,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _firestore = FirestoreService();
  final Map<String, int> _cart = {};
  int _tabIndex = 0;

  StreamSubscription<List<AppNotification>>? _notifSub;
  int _unreadCount = 0;
  bool _initialNotifLoaded = false;

  @override
  void initState() {
    super.initState();
    NotificationService.instance.init(userId: widget.userId);
    _notifSub = _firestore.streamNotifications(widget.userId).listen((list) {
      final unread = list.where((n) => !n.read).toList();
      if (_initialNotifLoaded && unread.isNotEmpty) {
        final latest = unread.first;
        NotificationService.instance.showLocalAlert(
          uniqueKey: 'fs_${latest.id}',
          title: latest.title,
          body: latest.body,
        );
      }
      _initialNotifLoaded = true;
      if (mounted) {
        setState(() => _unreadCount = unread.length);
      }
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  void _addToCart(Product product, int qtyToAdd) {
    setState(() {
      _cart[product.id] = (_cart[product.id] ?? 0) + qtyToAdd;
    });
  }

  void _updateCartQty(String productId, int delta) {
    setState(() {
      final next = (_cart[productId] ?? 0) + delta;
      if (next <= 0) {
        _cart.remove(productId);
      } else {
        _cart[productId] = next;
      }
    });
  }

  void _clearCart() {
    setState(() => _cart.clear());
  }

  int get _cartTotalCount => _cart.values.fold<int>(0, (a, b) => a + b);

  double _cartTotalAmount(List<Product> products, bool isDealer) {
    double sum = 0;
    for (final entry in _cart.entries) {
      final idx = products.indexWhere((p) => p.id == entry.key);
      if (idx != -1) {
        sum += products[idx].displayPrice(isDealer: isDealer) * entry.value;
      }
    }
    return sum;
  }

  void _openCart(UserProfile profile, List<Product> products) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CartCheckoutScreen(
          profile: profile,
          products: products,
          cart: _cart,
          onUpdateQty: _updateCartQty,
          onClearCart: _clearCart,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserProfile>(
      stream: _firestore.streamUserProfile(widget.userId, widget.fallbackEmail),
      builder: (context, profileSnap) {
        if (!profileSnap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final profile = profileSnap.data!;
        if (profile.isDealer) {
          return StreamBuilder<String>(
            stream: _firestore.streamDealerStatus(profile.uid),
            initialData: profile.dealerStatus,
            builder: (context, dealerSnap) {
              final liveStatus = dealerSnap.data ?? profile.dealerStatus;
              if (liveStatus != 'Approved') {
                return DealerPendingScreen(
                  profile: profile,
                  liveStatus: liveStatus,
                );
              }
              final approvedProfile = UserProfile(
                uid: profile.uid,
                name: profile.name,
                email: profile.email,
                phone: profile.phone,
                role: 'Dealer',
                dealerStatus: 'Approved',
                businessName: profile.businessName,
                city: profile.city,
                gstNumber: profile.gstNumber,
                address: profile.address,
                lat: profile.lat,
                lng: profile.lng,
                referralCode: profile.referralCode,
                referralCredits: profile.referralCredits,
              );
              return _buildMainStore(approvedProfile);
            },
          );
        }

        return _buildMainStore(profile);
      },
    );
  }

  Widget _buildMainStore(UserProfile profile) {
    return StreamBuilder<List<Product>>(
      stream: _firestore.streamProducts(),
      initialData: defaultProductCatalog,
      builder: (context, prodSnap) {
        final products = prodSnap.data ?? defaultProductCatalog;
        final isDealer = profile.isApprovedDealer;
        final totalRupees = _cartTotalAmount(products, isDealer);

        final pages = [
          CatalogScreen(
            profile: profile,
            products: products,
            cart: _cart,
            onAddToCart: _addToCart,
          ),
          OrdersScreen(userId: profile.uid),
          ServiceBookingScreen(profile: profile),
          NotificationsScreen(userId: profile.uid),
          ProfileScreen(
            profile: profile,
            themeController: widget.themeController,
          ),
        ];

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Icon(Icons.water_drop),
                const SizedBox(width: 8),
                Text(
                  isDealer ? 'AquaCare B2B' : 'AquaCare',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Toggle Dark Mode',
                onPressed: widget.themeController.toggle,
                icon: Icon(
                  widget.themeController.isDark
                      ? Icons.light_mode
                      : Icons.dark_mode,
                ),
              ),
              IconButton(
                tooltip: 'Cart',
                onPressed: () => _openCart(profile, products),
                icon: Badge(
                  isLabelVisible: _cart.isNotEmpty,
                  label: Text('$_cartTotalCount'),
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
              ),
            ],
          ),
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: pages[_tabIndex],
          ),
          floatingActionButton: _tabIndex == 0 && _cart.isNotEmpty
              ? FloatingActionButton.extended(
                  onPressed: () => _openCart(profile, products),
                  icon: const Icon(Icons.shopping_cart_checkout),
                  label: Text(
                    'Cart ($_cartTotalCount) · ₹${totalRupees.toStringAsFixed(0)}',
                  ),
                )
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon: Icon(Icons.storefront),
                label: 'Shop',
              ),
              const NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'Orders',
              ),
              const NavigationDestination(
                icon: Icon(Icons.build_outlined),
                selectedIcon: Icon(Icons.build),
                label: 'Service',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: _unreadCount > 0,
                  label: Text('$_unreadCount'),
                  child: const Icon(Icons.notifications_outlined),
                ),
                selectedIcon: const Icon(Icons.notifications),
                label: 'Alerts',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}

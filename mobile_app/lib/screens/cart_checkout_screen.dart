import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../models/order_model.dart';
import '../models/product.dart';
import '../models/user_profile.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../services/razorpay_service.dart';
import '../widgets/product_image.dart';
import 'map_picker_screen.dart';

class CartCheckoutScreen extends StatefulWidget {
  final UserProfile profile;
  final List<Product> products;
  final Map<String, int> cart;
  final void Function(String productId, int delta) onUpdateQty;
  final VoidCallback onClearCart;

  const CartCheckoutScreen({
    super.key,
    required this.profile,
    required this.products,
    required this.cart,
    required this.onUpdateQty,
    required this.onClearCart,
  });

  @override
  State<CartCheckoutScreen> createState() => _CartCheckoutScreenState();
}

class _CartCheckoutScreenState extends State<CartCheckoutScreen> {
  final _firestore = FirestoreService();
  final _razorpay = RazorpayService();
  late TextEditingController _addressCtrl;
  late TextEditingController _phoneCtrl;

  double? _lat;
  double? _lng;
  bool _placing = false;

  @override
  void initState() {
    super.initState();
    _addressCtrl = TextEditingController(text: widget.profile.address);
    _phoneCtrl = TextEditingController(text: widget.profile.phone);
    _lat = widget.profile.lat;
    _lng = widget.profile.lng;
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  List<MapEntry<Product, int>> get _cartEntries {
    final result = <MapEntry<Product, int>>[];
    for (final entry in widget.cart.entries) {
      final idx = widget.products.indexWhere((p) => p.id == entry.key);
      if (idx != -1 && entry.value > 0) {
        result.add(MapEntry(widget.products[idx], entry.value));
      }
    }
    return result;
  }

  double get _total {
    final isDealer = widget.profile.isApprovedDealer;
    return _cartEntries.fold<double>(
      0,
      (sum, e) => sum + e.key.displayPrice(isDealer: isDealer) * e.value,
    );
  }

  double get _mrpTotal {
    return _cartEntries.fold<double>(
      0,
      (sum, e) => sum + e.key.price * e.value,
    );
  }

  Future<void> _pickOnMap() async {
    final res = await Navigator.push<MapPickerResult>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialCoordinates:
              _lat != null && _lng != null ? LatLng(_lat!, _lng!) : null,
          initialAddress: _addressCtrl.text,
        ),
      ),
    );
    if (res != null && mounted) {
      setState(() {
        _addressCtrl.text = res.address;
        _lat = res.coordinates.latitude;
        _lng = res.coordinates.longitude;
      });
      await _firestore.updateSavedAddress(
        uid: widget.profile.uid,
        address: res.address,
        lat: _lat,
        lng: _lng,
        phone: _phoneCtrl.text.trim(),
      );
    }
  }

  Future<void> _payAndPlaceOrder() async {
    if (_cartEntries.isEmpty || _placing) return;
    if (_addressCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please pick a delivery address on the map or enter one.'),
        ),
      );
      return;
    }

    setState(() => _placing = true);
    try {
      final isDealer = widget.profile.isApprovedDealer;
      final orderTotal = _total;
      final items = _cartEntries.map((entry) {
        final unit = entry.key.displayPrice(isDealer: isDealer);
        return OrderLineItem(
          name: entry.key.name,
          category: entry.key.category,
          unitPrice: unit,
          quantity: entry.value,
          subtotal: unit * entry.value,
        );
      }).toList();

      final summary = items.length == 1
          ? items.first.name
          : '${items.first.name} + ${items.length - 1} more';

      final payRes = await _razorpay.startTestCheckout(
        context: context,
        amountInRupees: orderTotal,
        customerName: widget.profile.name,
        customerEmail: widget.profile.email,
        customerPhone: _phoneCtrl.text.trim(),
        description: summary,
      );

      if (!payRes.success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(payRes.errorMessage ?? 'Payment cancelled')),
          );
        }
        return;
      }

      try {
        await _firestore.updateSavedAddress(
          uid: widget.profile.uid,
          address: _addressCtrl.text.trim(),
          lat: _lat,
          lng: _lng,
          phone: _phoneCtrl.text.trim(),
        );
      } catch (_) {}

      final orderId = await _firestore.placeOrder(
        user: widget.profile,
        items: items,
        totalAmount: orderTotal,
        paymentId: payRes.paymentId,
        paymentMethod: payRes.methodLabel,
        deliveryAddress: _addressCtrl.text.trim(),
        lat: _lat,
        lng: _lng,
        contactPhone: _phoneCtrl.text.trim(),
      );

      final receipt = await NotificationService.instance.sendOrderNotifications(
        orderId: orderId,
        customerName: widget.profile.name,
        customerEmail: widget.profile.email,
        customerPhone: _phoneCtrl.text.trim(),
        amount: orderTotal,
        productSummary: summary,
        paymentId: payRes.paymentId,
      );

      widget.onClearCart();
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dlgCtx) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 56),
          title: Text(
            isDealer ? 'Bulk Order Placed!' : 'Payment & Order Confirmed!',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Firestore Order ID:',
                  style: Theme.of(dlgCtx).textTheme.labelMedium),
              SelectableText(
                orderId,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text('Razorpay Payment ID: ${payRes.paymentId}'),
              Text('Amount Paid: ₹${orderTotal.toStringAsFixed(2)}'),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  receipt.summary,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: orderId));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Order ID copied!')),
                );
              },
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy ID'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dlgCtx);
                Navigator.pop(context);
              },
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        final msg = e.toString();
        final isPermission = msg.contains('permission-denied');
        await showDialog<void>(
          context: context,
          builder: (errCtx) => AlertDialog(
            icon: const Icon(Icons.error_outline, color: Colors.red, size: 42),
            title: Text(
              isPermission ? 'Firestore Rules Required' : 'Checkout Failed',
            ),
            content: Text(
              isPermission
                  ? 'Firebase rejected the write with permission-denied.\n\nPlease copy project/AquaCare/firebase/firestore.rules into Firebase Console → Firestore Database → Rules and click Publish.'
                  : msg,
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(errCtx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = _cartEntries;
    final isDealer = widget.profile.isApprovedDealer;

    return Scaffold(
      appBar: AppBar(
        title: Text(isDealer ? 'Dealer Bulk Checkout' : 'Cart & Checkout'),
      ),
      body: entries.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 10),
                  Text('Your cart is empty', style: TextStyle(fontSize: 16)),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                ...entries.map((entry) {
                  final p = entry.key;
                  final qty = entry.value;
                  final price = p.displayPrice(isDealer: isDealer);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: SizedBox(
                        width: 52,
                        height: 52,
                        child: ProductImage(product: p, fit: BoxFit.contain),
                      ),
                      title: Text(
                        p.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '₹${price.toStringAsFixed(0)} × $qty = ₹${(price * qty).toStringAsFixed(0)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () {
                              widget.onUpdateQty(p.id, -1);
                              setState(() {});
                            },
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold)),
                          IconButton(
                            onPressed: () {
                              widget.onUpdateQty(p.id, 1);
                              setState(() {});
                            },
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 6),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, color: Colors.teal),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Delivery Address',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: _pickOnMap,
                              icon: const Icon(Icons.map, size: 18),
                              label: const Text('Pick on Map'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _addressCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Street / Area / Landmark',
                            hintText: 'Tap "Pick on Map" for OpenStreetMap GPS pin',
                          ),
                        ),
                        if (_lat != null && _lng != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Pinned Coordinates: ${_lat!.toStringAsFixed(5)}, ${_lng!.toStringAsFixed(5)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.teal,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Contact Phone (SMS & Delivery Updates)',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        if (isDealer && _mrpTotal > _total) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Retail MRP Value'),
                              Text(
                                '₹${_mrpTotal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('B2B Wholesale Savings'),
                              Text(
                                '-₹${(_mrpTotal - _total).toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Colors.teal,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(isDealer ? 'Wholesale Subtotal' : 'Subtotal'),
                            Text('₹${_total.toStringAsFixed(2)}'),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Delivery & Installation'),
                            Text('FREE', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Payable',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '₹${_total.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.teal,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: entries.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: _placing ? null : _payAndPlaceOrder,
                  icon: const Icon(Icons.payment),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      _placing
                          ? 'Processing Order...'
                          : 'Pay ₹${_total.toStringAsFixed(0)} · Razorpay Test',
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

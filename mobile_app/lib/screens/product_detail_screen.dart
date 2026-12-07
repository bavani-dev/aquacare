import 'package:flutter/material.dart';

import '../models/product.dart';
import '../widgets/image_lightbox.dart';
import '../widgets/product_image.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  final bool isDealer;
  final int currentCartQty;
  final ValueChanged<int> onAddToCart;

  const ProductDetailScreen({
    super.key,
    required this.product,
    required this.isDealer,
    required this.currentCartQty,
    required this.onAddToCart,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late int _qty;

  @override
  void initState() {
    super.initState();
    _qty = widget.isDealer ? widget.product.minDealerQty : 1;
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final activePrice = p.displayPrice(isDealer: widget.isDealer);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(p.category),
        actions: [
          IconButton(
            tooltip: 'Zoom Image',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ImageLightboxScreen(product: p),
                ),
              );
            },
            icon: const Icon(Icons.zoom_out_map),
          ),
        ],
      ),
      body: ListView(
        children: [
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ImageLightboxScreen(product: p),
                ),
              );
            },
            child: Container(
              height: 290,
              width: double.infinity,
              color: isDark ? const Color(0xFF1A2D42) : const Color(0xFFF3F8FC),
              padding: const EdgeInsets.all(20),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Hero(
                    tag: 'product_img_${p.id}',
                    child: ProductImage(product: p, fit: BoxFit.contain),
                  ),
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: Chip(
                      avatar: const Icon(Icons.zoom_in, size: 16),
                      label: const Text('Tap to Zoom'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Chip(label: Text(p.category)),
                    const SizedBox(width: 8),
                    Chip(
                      avatar: const Icon(Icons.star, color: Colors.amber, size: 16),
                      label: Text('${p.rating} (${p.reviewCount})'),
                    ),
                    const Spacer(),
                    Text(
                      p.stock > 0 ? 'In Stock (${p.stock})' : 'Out of Stock',
                      style: TextStyle(
                        color: p.stock > 0 ? Colors.green : Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  p.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${activePrice.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (widget.isDealer) ...[
                      Text(
                        'MRP ₹${p.price.toStringAsFixed(0)}',
                        style: const TextStyle(
                          decoration: TextDecoration.lineThrough,
                          color: Colors.grey,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.teal.shade700,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Dealer Rate (${p.wholesaleDiscountPercent}% off)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  p.description,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Key Highlights',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: p.specs
                      .map(
                        (s) => Chip(
                          avatar: const Icon(Icons.verified_outlined, size: 16),
                          label: Text(s),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 20),
                if (widget.isDealer) ...[
                  Text(
                    'Dealer Bulk Quick Select (MOQ ${p.minDealerQty})',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [1, 5, 10, 20]
                        .map(
                          (q) => ActionChip(
                            label: Text('+$q units'),
                            onPressed: () => setState(() => _qty += q),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    const Text(
                      'Quantity:',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                    const SizedBox(width: 12),
                    IconButton.outlined(
                      onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        '$_qty',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton.outlined(
                      onPressed: () => setState(() => _qty++),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: () {
              widget.onAddToCart(_qty);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Added $_qty × ${p.name} to cart'),
                ),
              );
            },
            icon: const Icon(Icons.shopping_cart_checkout),
            label: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Add $_qty to Cart · ₹${(activePrice * _qty).toStringAsFixed(0)}',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

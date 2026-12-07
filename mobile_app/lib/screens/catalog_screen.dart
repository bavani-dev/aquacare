import 'package:flutter/material.dart';

import '../data/product_catalog.dart';
import '../models/product.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  final UserProfile profile;
  final List<Product> products;
  final Map<String, int> cart;
  final void Function(Product product, int qtyToAdd) onAddToCart;

  const CatalogScreen({
    super.key,
    required this.profile,
    required this.products,
    required this.cart,
    required this.onAddToCart,
  });

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  String _category = 'All';
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final isDealer = widget.profile.isApprovedDealer;
    final filtered = widget.products.where((p) {
      final matchesCat = _category == 'All' || p.category == _category;
      final q = _search.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q);
      return matchesCat && matchesSearch;
    }).toList();

    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDealer
                  ? [const Color(0xFF064E3B), const Color(0xFF0F766E)]
                  : [AppTheme.primaryNavy, AppTheme.aquaAccent],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isDealer
                          ? 'Dealer Wholesale Portal'
                          : 'Pure Water. Better Living.',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isDealer ? 'B2B APPROVED' : '50+ PRODUCTS',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                isDealer
                    ? 'Welcome ${widget.profile.businessName.isNotEmpty ? widget.profile.businessName : widget.profile.name} · Wholesale bulk pricing active'
                    : 'Hi ${widget.profile.name} · RO Purifiers, Dispensers, Pumps & Spares',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => _search = v),
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search 52+ purifiers, membranes, pumps...',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            itemCount: productCategories.length,
            itemBuilder: (ctx, i) {
              final c = productCategories[i];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(c),
                  selected: _category == c,
                  onSelected: (_) => setState(() => _category = c),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Text(
                _category == 'All' ? 'All Products' : _category,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '${filtered.length} items',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No matching products found.'))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 88),
                  itemCount: filtered.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.68,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemBuilder: (ctx, index) {
                    final p = filtered[index];
                    final qty = widget.cart[p.id] ?? 0;
                    return ProductCard(
                      product: p,
                      isDealer: isDealer,
                      cartQty: qty,
                      onAdd: () => widget.onAddToCart(p, 1),
                      onAddBulk: isDealer ? () => widget.onAddToCart(p, 5) : null,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProductDetailScreen(
                              product: p,
                              isDealer: isDealer,
                              currentCartQty: qty,
                              onAddToCart: (q) => widget.onAddToCart(p, q),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class Product {
  final String id;
  final String name;
  final String category;
  final double price;
  final double wholesalePrice;
  final String description;
  final List<String> specs;
  final double rating;
  final int reviewCount;
  final int stock;
  final String imageAsset;
  final String imageUrl;
  final int minDealerQty;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.wholesalePrice,
    required this.description,
    required this.specs,
    this.rating = 4.7,
    this.reviewCount = 48,
    this.stock = 50,
    required this.imageAsset,
    this.imageUrl = '',
    this.minDealerQty = 3,
  });

  double displayPrice({required bool isDealer}) =>
      isDealer ? wholesalePrice : price;

  int get wholesaleDiscountPercent {
    if (price <= 0) return 0;
    return (((price - wholesalePrice) / price) * 100).round();
  }

  factory Product.fromMap(String id, Map<String, dynamic> map) {
    final price = (map['price'] as num?)?.toDouble() ?? 0;
    final wholesale =
        (map['wholesalePrice'] as num?)?.toDouble() ?? (price * 0.75).roundToDouble();
    final imageKey = (map['imageKey'] as String?) ?? '';
    return Product(
      id: id,
      name: (map['name'] as String?) ?? 'AquaCare Product',
      category: (map['category'] as String?) ?? 'Purifiers',
      price: price,
      wholesalePrice: wholesale,
      description: (map['description'] as String?) ??
          'Genuine AquaCare water purification product backed by warranty.',
      specs: (map['specs'] as List?)?.cast<String>() ??
          const ['Food-Grade Build', '1-Year Warranty', 'ISI Certified'],
      rating: (map['rating'] as num?)?.toDouble() ?? 4.7,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 42,
      stock: (map['stock'] as num?)?.toInt() ?? 50,
      imageAsset: assetForKey(imageKey, (map['category'] as String?) ?? ''),
      imageUrl: (map['imageUrl'] as String?) ?? '',
      minDealerQty: (map['minDealerQty'] as num?)?.toInt() ?? 3,
    );
  }

  static String assetForKey(String key, String category) {
    switch (key) {
      case 'purifier_copper':
        return 'assets/products/purifier_copper.jpg';
      case 'purifier_commercial':
        return 'assets/products/purifier_commercial.jpg';
      case 'pump_booster':
        return 'assets/products/pump_booster.jpg';
      case 'filters_set':
        return 'assets/products/filters_set.jpg';
      case 'spare_parts_kit':
        return 'assets/products/spare_parts_kit.jpg';
      case 'dispenser':
        return 'assets/products/dispenser.png';
      case 'accessories':
        return 'assets/products/accessories.png';
      case 'purifier_ro_uv':
        return 'assets/products/purifier.png';
      default:
        return defaultAssetForCategory(category);
    }
  }

  static String defaultAssetForCategory(String category) {
    switch (category) {
      case 'Dispensers':
        return 'assets/products/dispenser.png';
      case 'Pumps':
        return 'assets/products/pump_booster.jpg';
      case 'Filters':
        return 'assets/products/filters_set.jpg';
      case 'Spare Parts':
        return 'assets/products/spare_parts_kit.jpg';
      case 'Accessories':
        return 'assets/products/accessories.png';
      default:
        return 'assets/products/purifier_copper.jpg';
    }
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/data/product_catalog.dart';

void main() {
  test('Catalog contains 50+ products across all required categories', () {
    expect(defaultProductCatalog.length, greaterThanOrEqualTo(50));

    final categories = defaultProductCatalog.map((p) => p.category).toSet();
    expect(categories, containsAll(['Purifiers', 'Dispensers', 'Pumps', 'Filters', 'Spare Parts', 'Accessories']));

    for (final p in defaultProductCatalog) {
      expect(p.wholesalePrice, lessThan(p.price));
      expect(p.imageAsset, isNotEmpty);
    }
  });
}

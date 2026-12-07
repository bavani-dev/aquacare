import 'package:flutter/material.dart';

import '../models/product.dart';

class ProductImage extends StatelessWidget {
  final Product product;
  final BoxFit fit;

  const ProductImage({
    super.key,
    required this.product,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    if (product.imageUrl.isNotEmpty) {
      return Image.network(
        product.imageUrl,
        fit: fit,
        errorBuilder: (_, _, _) => Image.asset(
          product.imageAsset,
          fit: fit,
        ),
      );
    }
    return Image.asset(
      product.imageAsset,
      fit: fit,
    );
  }
}

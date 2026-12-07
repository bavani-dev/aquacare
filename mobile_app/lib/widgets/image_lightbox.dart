import 'package:flutter/material.dart';

import '../models/product.dart';
import 'product_image.dart';

class ImageLightboxScreen extends StatefulWidget {
  final Product product;

  const ImageLightboxScreen({super.key, required this.product});

  @override
  State<ImageLightboxScreen> createState() => _ImageLightboxScreenState();
}

class _ImageLightboxScreenState extends State<ImageLightboxScreen> {
  final TransformationController _controller = TransformationController();
  double _currentScale = 1.0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    setState(() {
      if (_currentScale > 1.1) {
        _currentScale = 1.0;
        _controller.value = Matrix4.identity();
      } else {
        _currentScale = 2.4;
        _controller.value = Matrix4.diagonal3Values(2.4, 2.4, 1.0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.product.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: _currentScale > 1.1 ? 'Reset zoom' : 'Zoom in',
            onPressed: _toggleZoom,
            icon: Icon(
              _currentScale > 1.1 ? Icons.zoom_out : Icons.zoom_in,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onDoubleTap: _toggleZoom,
              child: Center(
                child: InteractiveViewer(
                  transformationController: _controller,
                  minScale: 1.0,
                  maxScale: 4.5,
                  onInteractionEnd: (_) {
                    setState(() {
                      _currentScale = _controller.value.getMaxScaleOnAxis();
                    });
                  },
                  child: Hero(
                    tag: 'product_img_${widget.product.id}',
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: ProductImage(
                        product: widget.product,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Pinch or double-tap to inspect ${widget.product.name}',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../config/demo_config.dart';

/// Offline-aware image: bundled assets render directly, network URLs use
/// cache in real mode and a graceful placeholder in demo mode.
class DemoImage extends StatelessWidget {
  const DemoImage({super.key, required this.url, this.fit = BoxFit.cover, this.borderRadius = 12});
  final String url;
  final BoxFit fit;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (url.isEmpty) {
      child = _placeholder();
    } else if (url.startsWith('assets/')) {
      child = Image.asset(url, fit: fit, errorBuilder: (_, __, ___) => _placeholder());
    } else if (kDemoMode) {
      child = _placeholder();
    } else {
      child = CachedNetworkImage(
        imageUrl: url,
        fit: fit,
        errorWidget: (_, __, ___) => _placeholder(),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: child,
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFF3E4EC),
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image_outlined, size: 48, color: Color(0xFFC30960)),
          SizedBox(height: 4),
          Text('پیش‌نمایش نمایشی',
              style: TextStyle(fontSize: 11, color: Color(0xFF8A2453)),
              textDirection: TextDirection.rtl),
        ],
      ),
    );
  }
}

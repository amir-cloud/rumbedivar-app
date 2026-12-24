import 'package:flutter/material.dart';

import 'demo_image.dart';

/// Single-image advertising banner (page-builder block): full-width image,
/// tappable when a link target is configured in WP.
class AdBanner extends StatelessWidget {
  const AdBanner({super.key, required this.image, this.onTap});

  final String image;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (image.isEmpty) return const SizedBox.shrink();
    return AspectRatio(
      aspectRatio: 16 / 6,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: DemoImage(url: image, borderRadius: 16, fit: BoxFit.cover),
      ),
    );
  }
}

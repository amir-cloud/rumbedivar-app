import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_error.dart';
import '../../models/product.dart';
import '../../providers/cart_provider.dart';
import '../../theme/negarshop_theme.dart';
import '../demo_image.dart';
import 'card_style.dart';

/// Dispatcher: renders [product] in the given card [style].
/// Tap opens the detail page, the bag button adds to cart.
class ProductStyleCard extends ConsumerWidget {
  const ProductStyleCard({
    super.key,
    required this.product,
    required this.style,
    this.subtitle = '',
  });

  final Product product;
  final ProductCardStyle style;
  final String subtitle;

  void _open(BuildContext context) => context.push('/product/${product.id}');

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(cartProvider.notifier).add(product);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('به سبد اضافه شد')),
          );
      }
    } on AppError catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = CardInfo(product: product, subtitle: subtitle);
    final Widget card = switch (style) {
      ProductCardStyle.minimal => MinimalCard(info: info),
      ProductCardStyle.elevated => ElevatedCard(info: info),
      ProductCardStyle.outlined => OutlinedCard(info: info),
      ProductCardStyle.glass => GlassCard(info: info),
      ProductCardStyle.ecommerce => EcommerceCard(info: info, onAdd: () => _add(context, ref)),
      ProductCardStyle.horizontal => HorizontalCard(info: info),
      ProductCardStyle.dark => DarkCard(info: info),
      ProductCardStyle.gradient => GradientCard(info: info),
      ProductCardStyle.compact => CompactCard(info: info),
      ProductCardStyle.editorial => EditorialCard(info: info),
    };
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _open(context),
      child: card,
    );
  }
}

/// Precomputed display data shared by every style.
class CardInfo {
  CardInfo({required this.product, required this.subtitle});

  final Product product;
  final String subtitle;

  String get name => product.name;
  String get price => product.price.isNotEmpty ? product.price : '—';
  String get oldPrice =>
      (product.onSale && product.regularPrice.isNotEmpty) ? product.regularPrice : '';
  double get rating => product.rating;
  int get ratingCount => product.ratingCount;
  String get image => product.image.isNotEmpty ? product.image : (product.gallery.isNotEmpty ? product.gallery.first : '');

  String get tag {
    if (product.onSale) return 'حراج';
    if (product.rating >= 4.8) return 'محبوب';
    if (product.id % 4 == 0) return 'جدید';
    return '';
  }

  String get blurb => subtitle.isNotEmpty
      ? subtitle
      : (product.shortDescription.isNotEmpty ? product.shortDescription : 'روم به دیوار');
}

class _Art extends StatelessWidget {
  const _Art({required this.url, required this.height, this.radius = 18});

  final String url;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: url.isNotEmpty
          ? DemoImage(url: url, borderRadius: radius)
          : const Icon(Icons.image_outlined, size: 48),
    );
  }
}

class _PriceLine extends StatelessWidget {
  const _PriceLine({required this.info, this.light = false});

  final CardInfo info;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(info.price,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: light ? Colors.white : const Color(0xFF202333))),
        if (info.oldPrice.isNotEmpty) ...[
          const SizedBox(width: 8),
          Text(info.oldPrice,
              style: TextStyle(
                  fontSize: 12,
                  decoration: TextDecoration.lineThrough,
                  color: light ? Colors.white60 : Colors.black38)),
        ],
      ],
    );
  }
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({required this.info});

  final CardInfo info;

  @override
  Widget build(BuildContext context) {
    if (info.ratingCount <= 0) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, color: NegarColors.star, size: 17),
        const SizedBox(width: 2),
        Text(info.rating.toStringAsFixed(1),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: const Color(0xFFE84D67),
          borderRadius: BorderRadius.circular(7)),
      child: Text(text,
          style: const TextStyle(
              color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFC30960),
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onAdd,
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: Icon(Icons.add_shopping_cart_rounded,
              size: 19, color: Colors.black),
        ),
      ),
    );
  }
}

class _FavButton extends StatefulWidget {
  const _FavButton();

  @override
  State<_FavButton> createState() => _FavButtonState();
}

class _FavButtonState extends State<_FavButton> {
  bool _fav = false;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 17,
      backgroundColor: Colors.white,
      child: IconButton(
        padding: EdgeInsets.zero,
        iconSize: 18,
        icon: Icon(_fav ? Icons.favorite : Icons.favorite_border,
            color: Colors.black),
        onPressed: () => setState(() => _fav = !_fav),
      ),
    );
  }
}

// 01 · Minimal
class MinimalCard extends StatelessWidget {
  const MinimalCard({super.key, required this.info});

  final CardInfo info;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Art(url: info.image, height: 170),
          const SizedBox(height: 14),
          Text(info.blurb,
              style: const TextStyle(
                  fontSize: 10, color: Colors.black45, fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          Row(children: [
            Expanded(
                child: Text(info.name,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800))),
            const Icon(Icons.arrow_outward_rounded, size: 19),
          ]),
          const SizedBox(height: 10),
          _PriceLine(info: info),
        ],
      ),
    );
  }
}

// 02 · Elevated
class ElevatedCard extends StatelessWidget {
  const ElevatedCard({super.key, required this.info});

  final CardInfo info;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF343A56).withValues(alpha: 0.10),
              blurRadius: 28,
              offset: const Offset(0, 12))
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (info.tag.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                        color: const Color(0xFFFDE8F1),
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(info.tag,
                        style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFC30960))),
                  ),
                const SizedBox(height: 12),
                Text(info.name,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                Text(info.blurb,
                    style:
                        const TextStyle(color: Colors.black45, fontSize: 12)),
                const SizedBox(height: 13),
                _PriceLine(info: info),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 126, child: _Art(url: info.image, height: 145)),
        ],
      ),
    );
  }
}

// 03 · Outlined
class OutlinedCard extends StatelessWidget {
  const OutlinedCard({super.key, required this.info});

  final CardInfo info;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE0E2EA), width: 1.2),
      ),
      child: Row(
        children: [
          SizedBox(width: 112, child: _Art(url: info.image, height: 112)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(info.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 5),
                Text(info.blurb,
                    style:
                        const TextStyle(fontSize: 11, color: Colors.black45)),
                const SizedBox(height: 10),
                _PriceLine(info: info),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 04 · Glass
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.info});

  final CardInfo info;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
            colors: [Color(0xFFE5E9FF), Color(0xFFF7EAF2)]),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (info.tag.isNotEmpty)
                  Text(info.tag,
                      style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF6C6C8A))),
                const SizedBox(height: 9),
                Text(info.name,
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w900)),
                const SizedBox(height: 5),
                Text(info.blurb,
                    style:
                        const TextStyle(fontSize: 11, color: Colors.black54)),
                const SizedBox(height: 12),
                _PriceLine(info: info),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 118, child: _Art(url: info.image, height: 132)),
        ],
      ),
    );
  }
}

// 05 · E-commerce
class EcommerceCard extends StatelessWidget {
  const EcommerceCard({super.key, required this.info, required this.onAdd});

  final CardInfo info;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 15,
              offset: const Offset(0, 6))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              _Art(url: info.image, height: 180),
              if (info.tag.isNotEmpty)
                Positioned(top: 10, right: 10, child: _TagChip(text: info.tag)),
              const Positioned(top: 9, left: 9, child: _FavButton()),
            ],
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: Text(info.name,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800))),
            _RatingRow(info: info),
          ]),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(child: _PriceLine(info: info)),
            _AddButton(onAdd: onAdd),
          ]),
        ],
      ),
    );
  }
}

// 06 · Horizontal
class HorizontalCard extends StatelessWidget {
  const HorizontalCard({super.key, required this.info});

  final CardInfo info;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          SizedBox(width: 126, child: _Art(url: info.image, height: 132)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (info.tag.isNotEmpty)
                  Text(info.tag,
                      style: const TextStyle(
                          color: Color(0xFFC30960),
                          fontSize: 9,
                          fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text(info.name,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(info.blurb,
                    style:
                        const TextStyle(fontSize: 11, color: Colors.black45)),
                const SizedBox(height: 12),
                _PriceLine(info: info),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 07 · Dark premium
class DarkCard extends StatelessWidget {
  const DarkCard({super.key, required this.info});

  final CardInfo info;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF191B27),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF35394B)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info.tag.isNotEmpty ? info.tag : 'پیشنهاد ویژه',
                  style: const TextStyle(
                      color: Color(0xFFD7B879),
                      fontSize: 9,
                      fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 9),
                Text(info.name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                Text(info.blurb,
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 13),
                _PriceLine(info: info, light: true),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 116, child: _Art(url: info.image, height: 130)),
        ],
      ),
    );
  }
}

// 08 · Gradient
class GradientCard extends StatelessWidget {
  const GradientCard({super.key, required this.info});

  final CardInfo info;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7A1E4B), Color(0xFFC30960), Color(0xFFF83389)],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info.tag.isNotEmpty ? info.tag : 'تازه رسیده',
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 9,
                      fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                Text(info.name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(info.blurb,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 11)),
                const SizedBox(height: 13),
                _PriceLine(info: info, light: true),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(width: 112, child: _Art(url: info.image, height: 126)),
        ],
      ),
    );
  }
}

// 09 · Compact
class CompactCard extends StatelessWidget {
  const CompactCard({super.key, required this.info});

  final CardInfo info;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE9EAF0)),
      ),
      child: Row(
        children: [
          SizedBox(width: 72, child: _Art(url: info.image, height: 72, radius: 10)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(info.name,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(info.blurb,
                    style:
                        const TextStyle(fontSize: 10, color: Colors.black45)),
                const SizedBox(height: 6),
                Text(info.price,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          Icon(
              isRtl
                  ? Icons.chevron_left_rounded
                  : Icons.chevron_right_rounded,
              color: Colors.black),
        ],
      ),
    );
  }
}

// 10 · Editorial
class EditorialCard extends StatelessWidget {
  const EditorialCard({super.key, required this.info});

  final CardInfo info;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFEFC),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFEAE5DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              _Art(url: info.image, height: 220),
              Positioned(
                right: 12,
                top: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  color: const Color(0xFFFFFEFC),
                  child: Text(
                    info.tag.isNotEmpty ? info.tag : 'روم به دیوار',
                    style: const TextStyle(
                        fontSize: 9, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(info.blurb,
                        style: const TextStyle(
                            fontSize: 9,
                            color: Colors.black45,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Text(info.name,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 7),
                    const Text('طراحی‌شده برای استفاده روزمره.',
                        style:
                            TextStyle(fontSize: 11, color: Colors.black54)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(info.price,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Icon(isRtl
                      ? Icons.north_west_rounded
                      : Icons.north_east_rounded, size: 20),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

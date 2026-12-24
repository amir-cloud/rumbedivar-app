import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/product_prices.dart';
import '../demo_image.dart';
import '../home_product_card.dart';
import 'home_content.dart';
import 'home_style.dart';

const _brand = Color(0xFFC30960);
const _brandLight = Color(0xFFF83389);
const _ink = Color(0xFF202333);
const _muted = Color(0xFF777777);

/// Renders the landing [content] in the selected home [style].
class HomeStyleBody extends StatelessWidget {
  const HomeStyleBody({super.key, required this.content, required this.style});

  final HomeContent content;
  final HomeStyle style;

  @override
  Widget build(BuildContext context) {
    return switch (style) {
      HomeStyle.current => const SizedBox.shrink(),
      HomeStyle.minimal => _MinimalHome(content: content),
      HomeStyle.elevated => _ElevatedHome(content: content),
      HomeStyle.outlined => _OutlinedHome(content: content),
      HomeStyle.glass => _GlassHome(content: content),
      HomeStyle.ecommerce => _EcommerceHome(content: content),
      HomeStyle.horizontal => _HorizontalHome(content: content),
      HomeStyle.dark => _DarkHome(content: content),
      HomeStyle.gradient => _GradientHome(content: content),
      HomeStyle.compact => _CompactHome(content: content),
      HomeStyle.editorial => _EditorialHome(content: content),
    };
  }
}

// ---------- shared pieces ----------

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.subtitle, this.dark = false});

  final String title;
  final String subtitle;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : _ink;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('روم به دیوار',
                  style: TextStyle(
                      color: fg,
                      fontSize: 11,
                      fontWeight: FontWeight.w900)),
              const Spacer(),
              InkWell(
                onTap: () => context.push('/search'),
                child: Icon(Icons.search, color: fg),
              ),
              const SizedBox(width: 16),
              InkWell(
                onTap: () => context.push('/cart'),
                child: Icon(Icons.shopping_bag_outlined, color: fg),
              ),
            ],
          ),
          if (title.trim().isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(title,
                style: TextStyle(
                    color: fg,
                    fontSize: 32,
                    height: 1.25,
                    fontWeight: FontWeight.w800)),
          ],
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(subtitle,
                style: TextStyle(
                    color: dark ? Colors.white60 : _muted, fontSize: 13)),
          ],
        ],
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips(
      {required this.categories, this.dark = false, this.outlined = false});

  final List<HomeCategory> categories;
  final bool dark;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final labels = ['همه', ...categories.map((c) => c.name)];
    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final active = i == 0;
          return InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: () {
              if (i == 0) {
                context.go('/catalog');
              } else {
                final c = categories[i - 1];
                if (c.id.isNotEmpty) {
                  context.push('/category/${c.id}', extra: c.name);
                } else {
                  context.go('/catalog');
                }
              }
            },
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: active
                    ? (dark ? Colors.white : _brand)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(30),
                border: outlined || !active
                    ? Border.all(
                        color: dark
                            ? Colors.white24
                            : const Color(0xFFE3E1DC))
                    : null,
              ),
              child: Text(
                labels[i],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: active
                      ? (dark ? _ink : Colors.white)
                      : (dark ? Colors.white70 : _ink),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title,
      {this.dark = false, this.trailing = 'مشاهده همه', this.onTap});

  final String title;
  final bool dark;
  final String trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
      child: Row(
        children: [
          Text(title,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: dark ? Colors.white : _ink)),
          const Spacer(),
          InkWell(
            onTap: onTap ?? () => context.go('/catalog'),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(trailing,
                    style: TextStyle(
                        fontSize: 12,
                        color: dark ? Colors.white60 : _muted,
                        fontWeight: FontWeight.w600)),
                const SizedBox(width: 4),
                // arrow_forward auto-flips in RTL (matchTextDirection on the
                // IconData); arrow_back would flip to point right in RTL.
                Icon(Icons.arrow_forward,
                    size: 14, color: dark ? Colors.white60 : _muted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeProductCard extends StatelessWidget {
  const _HomeProductCard(
    this.p, {
    this.dark = false,
    this.outlined = false,
    this.compact = false,
    this.shadow = false,
  });

  final HomeProduct p;
  final bool dark;
  final bool outlined;
  final bool compact;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final priceVal = parseOfferPrice(p.price);
    final oldVal = parseOfferPrice(p.oldPrice);
    final percent = (oldVal != null &&
            priceVal != null &&
            oldVal > 0 &&
            oldVal > priceVal)
        ? ((oldVal - priceVal) / oldVal * 100).round()
        : null;
    return InkWell(
      borderRadius: BorderRadius.circular(compact ? 15 : 20),
      onTap: p.productId != null && p.productId!.isNotEmpty
          ? () => context.push('/product/${p.productId}')
          : null,
      child: Container(
        width: compact ? 150 : 168,
        padding: EdgeInsets.all(compact ? 8 : 10),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF202020) : Colors.white,
          borderRadius: BorderRadius.circular(compact ? 15 : 20),
          border: outlined
              ? Border.all(
                  color: dark ? Colors.white24 : const Color(0xFFE4E1DC))
              : null,
          boxShadow: shadow
              ? [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.09),
                      blurRadius: 22,
                      offset: const Offset(0, 8))
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: compact ? 108 : 140,
              width: double.infinity,
              child: p.imageUrl.isNotEmpty
                  ? DemoImage(url: p.imageUrl, borderRadius: 14)
                  : const Icon(Icons.image_outlined, size: 40),
            ),
            const SizedBox(height: 10),
            Text(p.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: compact ? 12 : 14,
                    fontWeight: FontWeight.w700,
                    color: dark ? Colors.white : _ink)),
            const SizedBox(height: 3),
            if (p.category.isNotEmpty)
              Text(p.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 10,
                      color: dark ? Colors.white54 : _muted)),
            if (p.rating > 0 || p.colors.isNotEmpty) ...[
              const SizedBox(height: 5),
              Row(
                children: [
                  if (p.rating > 0)
                    Expanded(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded,
                              color: Color(0xFFFFB547), size: 13),
                          const SizedBox(width: 2),
                          Flexible(
                            child: Text(p.rating.toStringAsFixed(1),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: dark ? Colors.white : _ink)),
                          ),
                          if (p.ratingCount > 0)
                            Flexible(
                              child: Text(' (${p.ratingCount})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: dark
                                          ? Colors.white54
                                          : _muted)),
                            ),
                        ],
                      ),
                    ),
                  for (var i = 0; i < p.colors.length; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: p.colors[i],
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black12),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            if (p.shortDescription.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(p.shortDescription,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 10, color: dark ? Colors.white54 : _muted)),
            ],
            const SizedBox(height: 7),
            Align(
              alignment: Alignment.bottomLeft,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (percent != null || p.oldPrice.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (percent != null && percent > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE53935),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text('٪$percent',
                                  style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white)),
                            ),
                          if (percent != null &&
                              percent > 0 &&
                              p.oldPrice.isNotEmpty)
                            const SizedBox(width: 6),
                          if (p.oldPrice.isNotEmpty)
                            Flexible(
                              child: ThinStrikeText(p.oldPrice,
                                style: TextStyle(
                                    fontSize: 12,
                                    color: (dark
                                            ? Colors.white54
                                            : _muted)
                                        .withValues(alpha: 0.55),
                                    decoration: TextDecoration.lineThrough,
                                    decorationThickness: 0.5,
                                    decorationColor: (dark
                                            ? Colors.white54
                                            : _muted)
                                        .withValues(alpha: 0.55)))),
                        ],
                      ),
                    if (percent != null || p.oldPrice.isNotEmpty)
                      const SizedBox(height: 3),
                    Text(p.price.isNotEmpty ? p.price : '—',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: dark ? Colors.white : _ink)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow(this.products,
      {this.dark = false,
      this.outlined = false,
      this.compact = false,
      this.shadow = false});

  final List<HomeProduct> products;
  final bool dark;
  final bool outlined;
  final bool compact;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Text('محصولی برای نمایش نیست'),
      );
    }
    return SizedBox(
      height: compact ? 260 : 304,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) => _HomeProductCard(products[i],
            dark: dark, outlined: outlined, compact: compact, shadow: shadow),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.eyebrow,
    required this.headline,
    required this.color,
    required this.fg,
    this.shadow = false,
  });

  final String eyebrow;
  final String headline;
  final Color color;
  final Color fg;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.go('/catalog'),
        child: Container(
          height: 135,
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(20),
            boxShadow: shadow
                ? [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 22,
                        offset: const Offset(0, 8))
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(eyebrow,
                  style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: fg.withValues(alpha: 0.65))),
              const SizedBox(height: 8),
              Text(headline,
                  style: TextStyle(
                      fontSize: 23, fontWeight: FontWeight.w800, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- 01 · minimal ----------

class _MinimalHome extends StatelessWidget {
  const _MinimalHome({required this.content});

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Header(title: content.heroTitle, subtitle: content.heroSubtitle),
        _CategoryChips(categories: content.categories),
        _SectionTitle('تازه رسیده‌ها',
            onTap: () => context.go('/catalog')),
        _ProductRow(content.products),
        _SectionTitle('پیشنهاد سردبیر',
            onTap: () => context.go('/catalog')),
        _Banner(
          eyebrow: 'گزیده امروز',
          headline: content.ctaText,
          color: const Color(0xFFF3E4EC),
          fg: _brand,
        ),
        const SizedBox(height: 22),
      ],
    );
  }
}

// ---------- 02 · elevated ----------

class _ElevatedHome extends StatelessWidget {
  const _ElevatedHome({required this.content});

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Header(title: content.heroTitle, subtitle: content.heroSubtitle),
        _CategoryChips(categories: content.categories),
        _SectionTitle('پرفروش‌های امروز',
            onTap: () => context.go('/catalog')),
        _ProductRow(content.products, shadow: true),
        _SectionTitle('منتخب برای شما',
            onTap: () => context.go('/catalog')),
        _Banner(
          eyebrow: 'پیشنهاد هفته',
          headline: 'ست‌های آماده با تخفیف ویژه',
          color: const Color(0xFFFCE4EC),
          fg: _ink,
          shadow: true,
        ),
        const SizedBox(height: 22),
      ],
    );
  }
}

// ---------- 03 · outlined ----------

class _OutlinedHome extends StatelessWidget {
  const _OutlinedHome({required this.content});

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Header(title: content.heroTitle, subtitle: content.heroSubtitle),
        _CategoryChips(categories: content.categories, outlined: true),
        _SectionTitle('مشاهده کالکشن',
            onTap: () => context.go('/catalog')),
        _ProductRow(content.products, outlined: true),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                border: Border.all(color: _ink),
                borderRadius: BorderRadius.circular(18)),
            child: const Row(
              children: [
                Icon(Icons.local_shipping_outlined),
                SizedBox(width: 12),
                Expanded(
                  child: Text('ارسال محرمانه برای همه سفارش‌ها',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ---------- 04 · glass ----------

class _GlassHome extends StatelessWidget {
  const _GlassHome({required this.content});

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFBE4EE), Color(0xFFF4E4DF), Color(0xFFE5E1F7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  color: Colors.white.withValues(alpha: 0.45),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('روم به دیوار',
                              style: TextStyle(
                                  fontWeight: FontWeight.w900, fontSize: 11)),
                          const Spacer(),
                          InkWell(
                              onTap: () => context.push('/search'),
                              child: const Icon(Icons.search)),
                          const SizedBox(width: 14),
                          InkWell(
                              onTap: () => context.push('/cart'),
                              child:
                                  const Icon(Icons.shopping_bag_outlined)),
                        ],
                      ),
                      const SizedBox(height: 22),
                      if (content.heroTitle.trim().isNotEmpty)
                        Text(content.heroTitle,
                            style: const TextStyle(
                                fontSize: 30, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 7),
                      Text(content.heroSubtitle,
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF555555))),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _CategoryChips(categories: content.categories),
          _SectionTitle('برگزیده برای شما',
              onTap: () => context.go('/catalog')),
          _ProductRow(content.products, shadow: true),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ---------- 05 · ecommerce ----------

class _EcommerceHome extends StatelessWidget {
  const _EcommerceHome({required this.content});

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          color: _brand,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: const Text('ارسال محرمانه برای همه سفارش‌ها',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
        ),
        _Header(title: content.heroTitle, subtitle: content.heroSubtitle),
        _CategoryChips(categories: content.categories),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: _SalePanel(onTap: () => context.go('/catalog')),
        ),
        _SectionTitle('پرفروش‌ها',
            trailing: 'دیدن همه', onTap: () => context.go('/catalog')),
        _ProductRow(content.products),
        _SectionTitle('دسته‌بندی‌ها', onTap: () => context.go('/catalog')),
        _CategoryTiles(
            categories: content.categories.take(3).toList()),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _SalePanel extends StatelessWidget {
  const _SalePanel({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: const Color(0xFFFCE4EC),
            borderRadius: BorderRadius.circular(18)),
        child: const Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('پیشنهاد محدود',
                      style: TextStyle(
                          fontSize: 9, fontWeight: FontWeight.w900)),
                  SizedBox(height: 5),
                  Text('تا ۳۰٪ تخفیف',
                      style: TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w900)),
                  Text('منتخبی از محبوب‌ترین‌ها',
                      style: TextStyle(fontSize: 11, color: _muted)),
                ],
              ),
            ),
            Icon(Icons.local_offer_outlined, size: 42, color: _brand),
          ],
        ),
      ),
    );
  }
}

class _CategoryTiles extends StatelessWidget {
  const _CategoryTiles({required this.categories});

  final List<HomeCategory> categories;

  @override
  Widget build(BuildContext context) {
    final tiles = categories.isEmpty
        ? const [
            HomeCategory(id: '', name: 'مراقبت'),
            HomeCategory(id: '', name: 'آرایشی'),
            HomeCategory(id: '', name: 'عطر'),
          ]
        : categories;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            Expanded(child: _Tile(category: tiles[i])),
            if (i < tiles.length - 1) const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.category});

  final HomeCategory category;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        if (category.id.isNotEmpty) {
          context.push('/category/${category.id}', extra: category.name);
        } else {
          context.go('/catalog');
        }
      },
      child: Container(
        height: 92,
        decoration: BoxDecoration(
            color: const Color(0xFFFCE4EC),
            borderRadius: BorderRadius.circular(14)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.grid_view_rounded, color: _brand),
            const SizedBox(height: 5),
            Text(category.name,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

// ---------- 06 · horizontal ----------

class _HorizontalHome extends StatelessWidget {
  const _HorizontalHome({required this.content});

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Header(title: content.heroTitle, subtitle: content.heroSubtitle),
        _CategoryChips(categories: content.categories),
        _SectionTitle('منتخب‌ها', onTap: () => context.go('/catalog')),
        ...content.products.map((p) => _HorizontalProduct(product: p)),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _HorizontalProduct extends StatelessWidget {
  const _HorizontalProduct({required this.product});

  final HomeProduct product;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: product.productId != null && product.productId!.isNotEmpty
            ? () => context.push('/product/${product.productId}')
            : null,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE8E5DF)),
              borderRadius: BorderRadius.circular(18),
              color: Colors.white),
          child: Row(
            children: [
              SizedBox(
                width: 92,
                height: 92,
                child: product.imageUrl.isNotEmpty
                    ? DemoImage(url: product.imageUrl, borderRadius: 12)
                    : const Icon(Icons.image_outlined),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (product.category.isNotEmpty)
                      Text(product.category,
                          style: const TextStyle(
                              fontSize: 9, color: _muted)),
                    const SizedBox(height: 5),
                    Text(product.name,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 7),
                    Text(
                        product.price.isNotEmpty ? product.price : '—',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- 07 · dark premium ----------

class _DarkHome extends StatelessWidget {
  const _DarkHome({required this.content});

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(
              title: content.heroTitle,
              subtitle: content.heroSubtitle,
              dark: true),
          _CategoryChips(categories: content.categories, dark: true),
          _SectionTitle('منتخب لوکس',
              dark: true, onTap: () => context.go('/catalog')),
          _ProductRow(content.products, dark: true),
          _SectionTitle('ساخته‌شده برای ماندن',
              dark: true, onTap: () => context.go('/catalog')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => context.go('/catalog'),
              child: Container(
                height: 145,
                decoration: BoxDecoration(
                    color: const Color(0xFF2A1B22),
                    borderRadius: BorderRadius.circular(20)),
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('پیشنهاد ویژه اعضا',
                          style: TextStyle(
                              color: Color(0xFFF8BBD0),
                              fontSize: 10,
                              fontWeight: FontWeight.w800)),
                      SizedBox(height: 8),
                      Text('زیبایی،\nبی‌صدا و محرمانه.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              height: 1.4,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ---------- 08 · gradient ----------

class _GradientHome extends StatelessWidget {
  const _GradientHome({required this.content});

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_brand, _brandLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('روم به دیوار',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w900)),
                    const Spacer(),
                    InkWell(
                        onTap: () => context.push('/search'),
                        child: const Icon(Icons.search,
                            color: Colors.white)),
                    const SizedBox(width: 14),
                    InkWell(
                        onTap: () => context.push('/cart'),
                        child: const Icon(
                            Icons.shopping_bag_outlined,
                            color: Colors.white)),
                  ],
                ),
                const SizedBox(height: 32),
                if (content.heroTitle.trim().isNotEmpty)
                  Text(content.heroTitle,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          height: 1.4,
                          fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Text(content.heroSubtitle,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 18),
                InkWell(
                  onTap: () => context.go('/catalog'),
                  child: Text(content.ctaText,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ),
        _CategoryChips(categories: content.categories),
        _SectionTitle('رنگ روز تو',
            onTap: () => context.go('/catalog')),
        _ProductRow(content.products),
        const SizedBox(height: 22),
      ],
    );
  }
}

// ---------- 09 · compact ----------

class _CompactHome extends StatelessWidget {
  const _CompactHome({required this.content});

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    final first = content.products.take(4).toList();
    final second = content.products.length > 4
        ? content.products.skip(4).take(4).toList()
        : content.products.take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Row(
            children: [
              const Text('روم به دیوار',
                  style: TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w900)),
              const Spacer(),
              _IconCircle(icon: Icons.search,
                  onTap: () => context.push('/search')),
              const SizedBox(width: 8),
              _IconCircle(icon: Icons.shopping_bag_outlined,
                  onTap: () => context.push('/cart')),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.go('/catalog'),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                  color: const Color(0xFFFCE4EC),
                  borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(content.ctaText,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 6),
                        if (content.heroTitle.trim().isNotEmpty)
                          Text(content.heroTitle,
                              style: const TextStyle(
                                  fontSize: 21,
                                  height: 1.4,
                                  fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  if (content.heroImage.isNotEmpty)
                    SizedBox(
                      width: 84,
                      height: 84,
                      child: DemoImage(
                          url: content.heroImage, borderRadius: 12),
                    )
                  else
                    const Icon(Icons.shopping_bag_outlined,
                        size: 48, color: _brand),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _CategoryChips(categories: content.categories),
        _SectionTitle('محبوب‌های امروز',
            onTap: () => context.go('/catalog')),
        _ProductRow(first, compact: true),
        _SectionTitle('دیده‌شده اخیر',
            onTap: () => context.go('/catalog')),
        _ProductRow(second, compact: true),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _IconCircle extends StatelessWidget {
  const _IconCircle({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: const BoxDecoration(
            color: Color(0xFFF1F0EC), shape: BoxShape.circle),
        child: Icon(icon, size: 18),
      ),
    );
  }
}

// ---------- 10 · editorial ----------

class _EditorialHome extends StatelessWidget {
  const _EditorialHome({required this.content});

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    final heroArt = content.heroImage.isNotEmpty
        ? content.heroImage
        : (content.products.isNotEmpty
            ? content.products.first.imageUrl
            : '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
          child: Row(
            children: [
              const Text('گزیده روم به دیوار',
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w900)),
              const Spacer(),
              InkWell(
                  onTap: () => context.go('/catalog'),
                  child: const Icon(Icons.menu)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: InkWell(
            onTap: () => context.go('/catalog'),
            child: Container(
              height: 245,
              decoration: BoxDecoration(
                  color: const Color(0xFFF3E4EC),
                  borderRadius: BorderRadius.circular(4)),
              child: Stack(
                children: [
                  if (heroArt.isNotEmpty)
                    Positioned.fill(
                        child: DemoImage(url: heroArt, borderRadius: 4))
                  else
                    const Positioned(
                        right: 18,
                        bottom: 8,
                        child: Icon(Icons.spa_outlined,
                            size: 110, color: _brand)),
                  Positioned(
                    right: 18,
                    top: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('شماره ۰۸ / کلاسیک‌های تازه',
                            style: TextStyle(
                                fontSize: 8, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 18),
                        if (content.heroTitle.trim().isNotEmpty)
                          Text(content.heroTitle,
                              style: const TextStyle(
                                  fontSize: 30,
                                  height: 1.3,
                                  fontWeight: FontWeight.w800)),
                        const SizedBox(height: 10),
                        Text(content.heroSubtitle,
                            style:
                                const TextStyle(fontSize: 10)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Row(
            children: [
              Text(content.ctaText,
                  style: const TextStyle(
                      fontSize: 9, fontWeight: FontWeight.w900)),
              const Spacer(),
              InkWell(
                onTap: () => context.go('/catalog'),
                child: const Text('مجموعه کامل',
                    style: TextStyle(fontSize: 9, color: _muted)),
              ),
            ],
          ),
        ),
        _SectionTitle('منتخب سردبیر',
            onTap: () => context.go('/catalog')),
        _ProductRow(content.products),
        const Padding(
          padding: EdgeInsets.all(20),
          child: Text(
              'طراحی خوب، جایگاهش را پیدا می‌کند؛ تکه‌هایی ماندگار که برای کیفیت و جزئیات کوچکشان انتخاب شده‌اند.',
              style: TextStyle(
                  fontSize: 13, height: 1.8, color: Color(0xFF555555))),
        ),
      ],
    );
  }
}

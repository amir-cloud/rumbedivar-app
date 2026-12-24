import 'dart:ui' show Color;

import '../../config/demo_config.dart';
import '../../demo/demo_data.dart' as demo;
import '../../models/product.dart';
import '../../models/product_colors.dart';

/// Lightweight view-models the home styles render.
/// Built from the landing payload, with demo seed fallback in demo mode.
class HomeProduct {
  const HomeProduct({
    this.productId,
    this.name = '',
    this.category = '',
    this.price = '',
    this.oldPrice = '',
    this.imageUrl = '',
    this.rating = 0,
    this.ratingCount = 0,
    this.onSale = false,
    this.shortDescription = '',
    this.colors = const [],
  });

  final String? productId;
  final String name;
  final String category;
  final String price;
  final String oldPrice;
  final String imageUrl;
  final double rating;
  final int ratingCount;
  final bool onSale;
  final String shortDescription;
  final List<Color> colors;

  factory HomeProduct.fromProduct(Product p, {String category = ''}) {
    return HomeProduct(
      productId: '${p.id}',
      name: p.name,
      category: category,
      price: p.price,
      oldPrice: p.onSale ? p.regularPrice : '',
      imageUrl: p.image.isNotEmpty ? p.image : kDemoArt(p),
      rating: p.rating,
      ratingCount: p.ratingCount,
      onSale: p.onSale,
      shortDescription:
          p.shortDescription.isNotEmpty ? p.shortDescription : p.subtitle,
      colors: p.colors
          .map(colorFromHex)
          .whereType<Color>()
          .toList(),
    );
  }

  static String kDemoArt(Product p) =>
      p.gallery.isNotEmpty ? p.gallery.first : '';
}

class HomeCategory {
  const HomeCategory({this.id = '', this.name = ''});

  final String id;
  final String name;
}

class HomeContent {
  const HomeContent({
    required this.heroTitle,
    required this.heroSubtitle,
    required this.heroImage,
    required this.ctaText,
    required this.products,
    required this.categories,
  });

  final String heroTitle;
  final String heroSubtitle;
  final String heroImage;
  final String ctaText;
  final List<HomeProduct> products;
  final List<HomeCategory> categories;

  /// Builds content from the landing payload.
  /// Empty landing lists fall back to demo seeds in demo mode (so the
  /// style showcase always has something to render).
  factory HomeContent.fromLanding(dynamic landing) {
    final featured = (landing.featured as List?) ?? const [];
    final cats = (landing.categories as List?) ?? const [];

    final catById = <String, String>{};
    final categories = <HomeCategory>[];
    for (final c in cats.whereType<Map>()) {
      final id = '${c['id'] ?? c['slug'] ?? ''}';
      final name = '${c['name'] ?? ''}';
      if (name.isEmpty) continue;
      if (id.isNotEmpty) catById[id] = name;
      categories.add(HomeCategory(id: id, name: name));
    }

    String catNameOf(Map m) {
      final ids = m['category_ids'] ?? m['categoryIds'];
      if (ids is List && ids.isNotEmpty) {
        for (final id in ids) {
          final n = catById['$id'];
          if (n != null) return n;
        }
      }
      return '';
    }

    var products = featured.whereType<Map>().map((m) {
      final img = m['image'] ?? m['images'];
      final imgStr = img is List && img.isNotEmpty
          ? '${img.first is Map ? img.first['src'] : img.first}'
          : '${img ?? ''}';
      final map = Map<String, dynamic>.from(m);
      return HomeProduct(
        productId: m['id'] != null ? '${m['id']}' : null,
        name: '${m['name'] ?? ''}',
        category: catNameOf(m),
        price: '${m['price'] ?? ''}',
        oldPrice: '${m['regular_price'] ?? m['regularPrice'] ?? ''}',
        imageUrl: imgStr,
        rating: productRatingOf(map),
        ratingCount: productRatingCountOf(map),
        onSale: m['on_sale'] == true || m['onSale'] == true,
        shortDescription: productShortDescriptionOf(map),
        colors: productColorsOf(map),
      );
    }).toList();

    var resolvedCats = categories;
    if (kDemoMode) {
      if (resolvedCats.isEmpty) {
        resolvedCats = demo.demoCategories
            .map((c) => HomeCategory(id: '${c.id}', name: c.name))
            .toList();
        final byId = {for (final c in resolvedCats) c.id: c.name};
        if (products.isEmpty) {
          products = demo.demoProducts
              .map((p) => HomeProduct.fromProduct(
                    p,
                    category: p.categoryIds.isNotEmpty
                        ? (byId['${p.categoryIds.first}'] ?? '')
                        : '',
                  ))
              .toList();
        }
      }
    }

    return HomeContent(
      heroTitle: '${landing.heroTitle ?? 'روم به دیوار'}',
      heroSubtitle: '${landing.heroSubtitle ?? ''}',
      heroImage: '${landing.heroImage ?? ''}',
      ctaText: '${landing.ctaText ?? 'مشاهده کاتالوگ'}',
      products: products,
      categories: resolvedCats,
    );
  }
}

import 'product_colors.dart';

/// Product / Category / Review DTOs per
/// plugin class-wc-controller.php::format_product (Issue #2 Step 3).
/// One optional extra service attached to a product (WP product meta).
class ProductService {
  final String title;
  final String description;
  const ProductService({this.title = '', this.description = ''});

  factory ProductService.fromJson(dynamic v) {
    if (v is Map) {
      return ProductService(
        title: (v['title'] ?? v['name'] ?? '').toString().trim(),
        description: (v['description'] ?? v['desc'] ?? '').toString().trim(),
      );
    }
    return ProductService(title: '$v'.trim());
  }
}

class Product {
  final int id;
  final String name;
  final String slug;
  final String type;
  final String price;
  final String regularPrice;
  final String salePrice;
  final bool onSale;
  final DateTime? saleStartsAt;
  final DateTime? saleEndsAt;
  final double rating;
  final int ratingCount;
  final bool inStock;
  final int stockQuantity;
  final String stockStatus;
  final List<String> gallery;
  final String image;
  final List<String> images;
  final String description;
  final String shortDescription;
  final List<int> categoryIds;
  final List<int> tagIds;
  final Map<String, dynamic> attributes;
  final List<Map<String, dynamic>> variations;
  final List<int> relatedIds;
  // Negarshop single-product extras (all optional, server may omit them).
  // Mirrors single-product/custom-*.php: sku, brand/subtitle, vendor (Dokan),
  // sales count, shipping time, club points, ribbons, video.
  final String sku;
  final String brand;
  final String subtitle;
  /// Product introduction + how-to-use text (WP product meta, optional).
  final String intro;
  final String usage;
  final List<ProductService> services;
  final String vendorName;
  final String vendorUrl;
  final int salesCount;
  final String shippingTime;
  final int clubPoints;
  final String videoUrl;
  final List<String> categoryNames;
  final List<Map<String, dynamic>> ribbons;

  /// Resolved color swatches as hex strings ('#RRGGBB'), from the API
  /// `colors` field or color attributes/variations.
  final List<String> colors;

  const Product({
    required this.id,
    this.name = '',
    this.slug = '',
    this.type = 'simple',
    this.price = '',
    this.regularPrice = '',
    this.salePrice = '',
    this.onSale = false,
    this.saleStartsAt,
    this.saleEndsAt,
    this.rating = 0,
    this.ratingCount = 0,
    this.inStock = true,
    this.stockQuantity = 0,
    this.stockStatus = 'instock',
    this.gallery = const [],
    this.image = '',
    this.images = const [],
    this.description = '',
    this.shortDescription = '',
    this.categoryIds = const [],
    this.tagIds = const [],
    this.attributes = const {},
    this.variations = const [],
    this.relatedIds = const [],
    this.sku = '',
    this.brand = '',
    this.subtitle = '',
    this.intro = '',
    this.usage = '',
    this.services = const [],
    this.vendorName = '',
    this.vendorUrl = '',
    this.salesCount = 0,
    this.shippingTime = '',
    this.clubPoints = 0,
    this.videoUrl = '',
    this.categoryNames = const [],
    this.ribbons = const [],
    this.colors = const [],
  });

  static List<String> _images(dynamic v) {
    if (v is List) {
      return v
          .map((e) {
            if (e is String) return e;
            if (e is Map && e['src'] != null) {
              return e['src'].toString();
            }
            return '';
          })
          .where((s) => s.isNotEmpty)
          .toList();
    }
    if (v is String && v.isNotEmpty) return [v];
    if (v is Map && v['src'] != null) {
      return [v['src'].toString()];
    }
    return const [];
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    DateTime? dateTime(dynamic value) {
      if (value is! String || value.isEmpty) return null;
      return DateTime.tryParse(value);
    }

    final gallery = _images(json['gallery'] ?? json['images']);
    final img = (json['image'] ?? json['image_url'] ?? '').toString();
    final first = gallery.isNotEmpty
        ? gallery.first
        : (img.isNotEmpty
            ? img
            : ((json['images'] is List && (json['images'] as List).isNotEmpty)
                ? _images(json['images']).firstOrNull ?? ''
                : ''));
    List<int> intList(dynamic v) {
      if (v is List) {
        return v
            .map((e) => (e as num?)?.toInt() ?? int.tryParse('$e') ?? 0)
            .where((e) => e != 0)
            .toList();
      }
      return const [];
    }

    final status = (json['stock_status'] ?? '').toString();
    final inStock = json['in_stock'] ?? json['inStock'] ?? json['is_in_stock'];
    List<String> strList(dynamic v) {
      if (v is List) {
        return v.map((e) => '$e').where((s) => s.isNotEmpty).toList();
      }
      return const [];
    }

    List<Map<String, dynamic>> ribbonList(dynamic v) {
      if (v is List) {
        return v
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return const [];
    }

    final vendor = json['vendor'] ?? json['store'] ?? json['seller'];
    final vendorMap = vendor is Map ? vendor : null;
    return Product(
      id: ((json['id']) as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      type: (json['type'] ?? 'simple').toString(),
      price: (json['price'] ?? '').toString(),
      regularPrice: (json['regular_price'] ?? json['regularPrice'] ?? '').toString(),
      salePrice: (json['sale_price'] ?? json['salePrice'] ?? '').toString(),
      onSale: (json['on_sale'] ?? json['onSale'] ?? false) == true,
      saleStartsAt: dateTime(
          json['date_on_sale_from'] ?? json['sale_start'] ?? json['saleStartsAt']),
      saleEndsAt: dateTime(
          json['date_on_sale_to'] ?? json['sale_end'] ?? json['saleEndsAt']),
      rating: ((json['rating'] ?? json['average_rating'] ?? 0) as num?)?.toDouble() ?? 0,
      ratingCount:
          ((json['rating_count'] ?? json['ratingCount'] ?? json['review_count'] ?? 0) as num?)?.toInt() ?? 0,
      inStock: inStock is bool
          ? inStock
          : (status.isNotEmpty ? status != 'outofstock' : true),
      stockQuantity:
          ((json['stock_quantity'] ?? json['stockQuantity'] ?? 0) as num?)?.toInt() ?? 0,
      stockStatus: status.isNotEmpty ? status : 'instock',
      gallery: gallery,
      image: first,
      images: gallery.isNotEmpty ? gallery : (first.isNotEmpty ? [first] : const []),
      description:
          (json['description'] ?? json['long_description'] ?? '').toString(),
      shortDescription:
          (json['short_description'] ?? json['shortDescription'] ?? '').toString(),
      categoryIds: intList(json['category_ids'] ?? json['categoryIds']),
      tagIds: intList(json['tag_ids'] ?? json['tagIds']),
      attributes: json['attributes'] is Map
          ? Map<String, dynamic>.from(json['attributes'] as Map)
          : const {},
      variations: json['variations'] is List
          ? (json['variations'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const [],
      relatedIds: intList(json['related_ids'] ??
          json['relatedIds'] ??
          json['related'] ??
          json['upsell_ids'] ??
          json['cross_sell_ids']),
      sku: (json['sku'] ?? '').toString(),
      brand: (json['brand'] ??
              json['brand_name'] ??
              (json['brands'] is List && (json['brands'] as List).isNotEmpty
                  ? (json['brands'] as List).first
                  : ''))
          .toString(),
      subtitle: (json['subtitle'] ??
              json['product_subtitle'] ??
              json['subtitle_text'] ??
              '')
          .toString(),
      intro: (json['intro'] ??
              json['product_intro'] ??
              json['_rumbedivar_intro'] ??
              '')
          .toString(),
      usage: (json['usage'] ??
              json['usage_instructions'] ??
              json['how_to_use'] ??
              json['_rumbedivar_usage'] ??
              '')
          .toString(),
      services: json['services'] is List
          ? (json['services'] as List)
              .map(ProductService.fromJson)
              .where((s) => s.title.isNotEmpty)
              .toList()
          : const [],
      vendorName: (vendorMap?['name'] ??
              vendorMap?['store_name'] ??
              json['vendor_name'] ??
              json['store_name'] ??
              json['seller_name'] ??
              '')
          .toString(),
      vendorUrl: (vendorMap?['url'] ??
              vendorMap?['shop_url'] ??
              json['vendor_url'] ??
              '')
          .toString(),
      salesCount: ((json['sales_count'] ??
                  json['total_sales'] ??
                  json['salesCount'] ??
                  0) as num?)
              ?.toInt() ??
          0,
      shippingTime: (json['shipping_time'] ??
              json['shippingTime'] ??
              json['shipping_time_text'] ??
              '')
          .toString(),
      clubPoints: ((json['club_points'] ??
                  json['clubPoints'] ??
                  json['club_point'] ??
                  0) as num?)
              ?.toInt() ??
          0,
      videoUrl: (json['video_url'] ?? json['videoUrl'] ?? json['product_video'] ?? '')
          .toString(),
      categoryNames: json['category_names'] is List
          ? strList(json['category_names'])
          : (json['categories'] is List
              ? (json['categories'] as List)
                  .map((e) => e is Map
                      ? (e['name'] ?? '').toString()
                      : '$e')
                  .where((s) => s.isNotEmpty)
                  .toList()
              : const []),
      ribbons: ribbonList(json['ribbons'] ?? json['badges']),
      colors: productColorHexesOf(json),
    );
  }
}

class ProductCategory {
  final int id;
  final String name;
  final String slug;
  final int count;
  final String image;

  const ProductCategory({
    required this.id,
    this.name = '',
    this.slug = '',
    this.count = 0,
    this.image = '',
  });

  factory ProductCategory.fromJson(Map<String, dynamic> j) {
    dynamic img = j['image'];
    if (img is Map) img = img['src'] ?? '';
    return ProductCategory(
      id: ((j['id']) as num?)?.toInt() ?? 0,
      name: (j['name'] ?? '').toString(),
      slug: (j['slug'] ?? '').toString(),
      count: ((j['count']) as num?)?.toInt() ?? 0,
      image: (img ?? '').toString(),
    );
  }
}

class ProductReview {
  final int id;
  final int productId;
  final String reviewer;
  final double rating;
  final String review;
  final String date;

  const ProductReview({
    required this.id,
    required this.productId,
    this.reviewer = '',
    this.rating = 0,
    this.review = '',
    this.date = '',
  });

  factory ProductReview.fromJson(Map<String, dynamic> j) {
    return ProductReview(
      id: ((j['id']) as num?)?.toInt() ?? 0,
      productId:
          ((j['product_id'] ?? j['productId'] ?? 0) as num?)?.toInt() ?? 0,
      reviewer: (j['reviewer'] ?? j['reviewer_name'] ?? j['author'] ?? '').toString(),
      rating: ((j['rating']) as num?)?.toDouble() ?? 0,
      review: (j['review'] ?? j['content'] ?? j['comment'] ?? '').toString(),
      date: (j['date_created'] ?? j['date'] ?? '').toString(),
    );
  }
}

/// Query for GET /products — never sends include_hidden (Step 3).
class ProductQuery {
  final int page;
  final int perPage;
  final String? category;
  final String? tag;
  final String? search;
  final String orderby;
  final String order;
  final bool? featured;
  final bool? onSale;
  final double? minPrice;
  final double? maxPrice;

  const ProductQuery({
    this.page = 1,
    this.perPage = 12,
    this.category,
    this.tag,
    this.search,
    this.orderby = 'date',
    this.order = 'desc',
    this.featured,
    this.onSale,
    this.minPrice,
    this.maxPrice,
  });

  ProductQuery copyWith({
    int? page,
    int? perPage,
    String? Function()? category,
    String? Function()? tag,
    String? Function()? search,
    String? orderby,
    String? order,
    bool? Function()? featured,
    bool? Function()? onSale,
    double? Function()? minPrice,
    double? Function()? maxPrice,
  }) {
    return ProductQuery(
      page: page ?? this.page,
      perPage: perPage ?? this.perPage,
      category: category != null ? category() : this.category,
      tag: tag != null ? tag() : this.tag,
      search: search != null ? search() : this.search,
      orderby: orderby ?? this.orderby,
      order: order ?? this.order,
      featured: featured != null ? featured() : this.featured,
      onSale: onSale != null ? onSale() : this.onSale,
      minPrice: minPrice != null ? minPrice() : this.minPrice,
      maxPrice: maxPrice != null ? maxPrice() : this.maxPrice,
    );
  }

  Map<String, String> toParams() {
    final m = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      'orderby': orderby,
      'order': order,
    };
    if (category != null && category!.isNotEmpty) {
      m['category'] = category!;
    }
    if (tag != null && tag!.isNotEmpty) m['tag'] = tag!;
    if (search != null && search!.isNotEmpty) m['search'] = search!;
    if (featured != null) m['featured'] = featured! ? 'true' : 'false';
    if (onSale != null) m['on_sale'] = onSale! ? 'true' : 'false';
    if (minPrice != null) m['min_price'] = '$minPrice';
    if (maxPrice != null) m['max_price'] = '$maxPrice';
    return m;
  }
}

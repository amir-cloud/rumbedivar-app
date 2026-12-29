import '../core/api_client.dart';
import '../core/app_error.dart';
import '../models/product.dart';

/// Catalog backed by rumbedivar/v1 (Issue #2 Step 3).
/// Never sends include_hidden — WP pre-filters hidden products server-side.
class CatalogService {
  CatalogService(this._api);
  final ApiClient _api;

  List<Product> _parseProducts(dynamic j) {
    final list = j is List
        ? j
        : (j is Map<String, dynamic>
            ? (j['data'] ?? j['products'] ?? j['items'])
            : null);
    if (list is List) {
      return list
          .whereType<Map<String, dynamic>>()
          .map(Product.fromJson)
          .where((p) => p.id != 0)
          .toList();
    }
    return const [];
  }

  Future<List<Product>> getProducts(ProductQuery q) async {
    final params = q.toParams();
    final qs = params.entries
        .map((e) =>
            '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    try {
      final j = await _api.get('/products?$qs');
      return _parseProducts(j);
    } on AppError {
      rethrow;
    }
  }

  Future<Product?> getProduct(int id) async {
    try {
      final j = await _api.get('/products/$id');
      final map = j is Map<String, dynamic>
          ? (j['data'] is Map<String, dynamic>
              ? j['data'] as Map<String, dynamic>
              : j)
          : null;
      if (map == null) return null;
      return Product.fromJson(map);
    } on AppError {
      rethrow;
    }
  }

  Future<List<ProductCategory>> getCategories() async {
    try {
      // Plugin route is /products/categories (see class-wc-controller.php).
      final j = await _api.get('/products/categories');
      final list = j is List
          ? j
          : (j is Map<String, dynamic> ? (j['data'] ?? j['categories']) : null);
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(ProductCategory.fromJson)
            .toList();
      }
      return const [];
    } on AppError {
      rethrow;
    }
  }

  /// GET /reviews?product_id= then server-filtered list.
  Future<List<ProductReview>> getReviewsFor(int productId) async {
    try {
      final j = await _api.get('/reviews?product_id=$productId&per_page=50');
      final list = j is List
          ? j
          : (j is Map<String, dynamic> ? (j['data'] ?? j['reviews']) : null);
      if (list is! List) return const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(ProductReview.fromJson)
          .where((r) => r.productId == 0 || r.productId == productId)
          .toList();
    } on AppError {
      rethrow;
    }
  }

  /// POST /reviews — moderated on server.
  Future<ProductReview?> submitReview({
    required int productId,
    required int rating,
    required String content,
  }) async {
    final j = await _api.post('/reviews', {
      'product_id': productId,
      'rating': rating,
      'content': content.trim(),
    });
    if (j is Map<String, dynamic>) {
      final data = j['review'] is Map<String, dynamic>
          ? j['review'] as Map<String, dynamic>
          : j;
      if (data['id'] != null) return ProductReview.fromJson(data);
    }
    return null;
  }

  /// GET `/products/attributes/<slug>/terms` for variation pickers.
  Future<List<Map<String, dynamic>>> getAttributeTerms(String slug) async {
    try {
      final s = slug.trim();
      if (s.isEmpty) return const [];
      final j = await _api
          .get('/products/attributes/${Uri.encodeComponent(s)}/terms');
      final list = j is Map<String, dynamic>
          ? (j['terms'] ?? j['data'] ?? const [])
          : const [];
      if (list is List) {
        return list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return const [];
    } on AppError {
      rethrow;
    }
  }
}

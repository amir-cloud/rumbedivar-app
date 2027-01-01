import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../core/result.dart';
import '../models/blog_post.dart';
import '../models/customer.dart';
import '../models/landing.dart';
import '../models/loyalty.dart';
import '../models/notification.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/store_config.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/blog_service.dart';
import '../services/cart_service.dart';
import '../services/catalog_service.dart';
import '../services/checkout_service.dart';
import '../services/geocoding_service.dart';
import '../services/loyalty_service.dart';
import '../services/notifications_service.dart';
import '../services/orders_service.dart';
import '../services/store_service.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final authServiceProvider = Provider<AuthService>(
    (ref) => AuthService(api: ref.watch(apiClientProvider)));

final tokenProvider = FutureProvider<String?>((ref) async {
  return ref.watch(authServiceProvider).getToken();
});

final meProvider = FutureProvider<User?>((ref) async {
  return ref.watch(authServiceProvider).getMe();
});

final storeServiceProvider =
    Provider<StoreService>((ref) => StoreService(ref.watch(apiClientProvider)));

final bootProvider = FutureProvider<
    ({StoreInfo store, AppConfig config, LandingData landing})>((ref) async {
  return ref.watch(storeServiceProvider).loadBoot();
});

final discountProvider =
    FutureProvider.family<AppDiscount?, double>((ref, subtotal) async {
  return ref.watch(storeServiceProvider).appDiscount(subtotal);
});

final catalogServiceProvider = Provider<CatalogService>(
    (ref) => CatalogService(ref.watch(apiClientProvider)));

final categoriesProvider =
    FutureProvider<List<ProductCategory>>((ref) async {
  return ref.watch(catalogServiceProvider).getCategories();
});

/// Discounted products for the Home «تخفیفات ویژه» rail when the landing
/// payload carries no (discounted) featured products.
final saleProductsProvider = FutureProvider<List<Product>>((ref) async {
  return ref
      .watch(catalogServiceProvider)
      .getProducts(const ProductQuery(onSale: true, perPage: 10));
});

/// Paginated products with infinite scroll (Step 3).
class ProductsState {
  final List<Product> items;
  final bool loading;
  final bool hasMore;
  final String? error;
  final ProductQuery query;
  const ProductsState({
    this.items = const [],
    this.loading = false,
    this.hasMore = true,
    this.error,
    this.query = const ProductQuery(),
  });

  ProductsState copyWith({
    List<Product>? items,
    bool? loading,
    bool? hasMore,
    String? Function()? error,
    ProductQuery? query,
  }) {
    return ProductsState(
      items: items ?? this.items,
      loading: loading ?? this.loading,
      hasMore: hasMore ?? this.hasMore,
      error: error != null ? error() : this.error,
      query: query ?? this.query,
    );
  }
}

class ProductsNotifier extends StateNotifier<ProductsState> {
  ProductsNotifier(this._service) : super(const ProductsState());
  final CatalogService _service;

  Future<void> loadFirst(ProductQuery q) async {
    state = ProductsState(query: q, loading: true);
    try {
      final items = await _service.getProducts(q);
      state = ProductsState(
        items: items,
        query: q,
        hasMore: items.length >= q.perPage,
      );
    } catch (e) {
      state = ProductsState(query: q, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    state = state.copyWith(loading: true);
    try {
      final next = state.query.copyWith(page: state.query.page + 1);
      final items = await _service.getProducts(next);
      state = state.copyWith(
        items: [...state.items, ...items],
        loading: false,
        hasMore: items.length >= next.perPage,
        query: next,
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: () => e.toString());
    }
  }

  void setQuery(ProductQuery q) => loadFirst(q);
}

final searchProductsProvider =
    StateNotifierProvider<ProductsNotifier, ProductsState>(
        (ref) => ProductsNotifier(ref.watch(catalogServiceProvider)));

final categoryProductsProvider = StateNotifierProvider.autoDispose
    .family<ProductsNotifier, ProductsState, String>(
        (ref, categoryId) {
  final notifier = ProductsNotifier(ref.watch(catalogServiceProvider));
  notifier.loadFirst(ProductQuery(category: categoryId));
  return notifier;
});

final productDetailProvider =
    FutureProvider.family<Product?, int>((ref, id) async {
  return ref.watch(catalogServiceProvider).getProduct(id);
});

final productReviewsProvider =
    FutureProvider.family<List<ProductReview>, int>((ref, id) async {
  return ref.watch(catalogServiceProvider).getReviewsFor(id);
});

final checkoutServiceProvider = Provider<CheckoutService>(
    (ref) => CheckoutService(ref.watch(apiClientProvider)));

final cartServiceProvider = Provider<CartService>(
    (ref) => const LocalCartService());

final gatewaysProvider =
    FutureProvider<List<PaymentGateway>>((ref) async {
  return ref.watch(checkoutServiceProvider).offlineGateways();
});

final ordersServiceProvider = Provider<OrdersService>(
    (ref) => OrdersService(ref.watch(apiClientProvider)));

final customerServiceProvider = Provider<CustomerService>(
    (ref) => CustomerService(ref.watch(apiClientProvider)));

/// Reverse geocoding for the address picker. Neshan key comes from the
/// server config (`maps.neshan_api_key`), then the NESHAN_API_KEY
/// dart-define; empty key → keyless Nominatim fallback inside the service.
final geocodingServiceProvider = Provider<GeocodingService>((ref) {
  final fromConfig = ref.watch(bootProvider).maybeWhen(
        data: (b) => b.config.maps.neshanApiKey,
        orElse: () => '',
      );
  final key = fromConfig.isNotEmpty
      ? fromConfig
      : const String.fromEnvironment('NESHAN_API_KEY');
  final service = GeocodingService(neshanApiKey: key);
  ref.onDispose(service.close);
  return service;
});

final ordersProvider =
    FutureProvider<List<OrderSummary>>((ref) async {
  return ref.watch(ordersServiceProvider).getOrders();
});

final orderDetailProvider =
    FutureProvider.family<OrderDetail?, int>((ref, id) async {
  return ref.watch(ordersServiceProvider).getOrder(id);
});

final orderStatusesProvider =
    FutureProvider<Map<String, String>>((ref) async {
  return ref.watch(ordersServiceProvider).getStatuses();
});

final customerProvider = FutureProvider<Customer?>((ref) async {
  return ref.watch(customerServiceProvider).getCustomer();
});

final notificationsServiceProvider = Provider<NotificationsService>(
    (ref) => NotificationsService(ref.watch(apiClientProvider)));

/// In-app notifications list; loads on creation so the Home bell badge
/// is ready without opening the notifications page first.
class NotificationsNotifier
    extends StateNotifier<AsyncValue<List<AppNotification>>> {
  NotificationsNotifier(this._service) : super(const AsyncLoading()) {
    refresh();
  }
  final NotificationsService _service;

  Future<void> refresh() async {
    try {
      state = AsyncData(await _service.getNotifications());
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> markRead(int id) async {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData([
      for (final n in current) n.id == id ? n.copyWith(isRead: true) : n,
    ]);
    try {
      await _service.markRead(id);
    } catch (_) {
      // Local state already updated; server sync is best-effort.
    }
  }

  Future<void> markAllRead() async {
    final current = state.valueOrNull;
    if (current == null || current.every((n) => n.isRead)) return;
    state = AsyncData([
      for (final n in current) n.copyWith(isRead: true),
    ]);
    try {
      await _service.markAllRead();
    } catch (_) {
      // Local state already updated; server sync is best-effort.
    }
  }
}

final notificationsProvider = StateNotifierProvider<NotificationsNotifier,
    AsyncValue<List<AppNotification>>>(
    (ref) => NotificationsNotifier(ref.watch(notificationsServiceProvider)));

final unreadNotificationsProvider = Provider<int>((ref) {
  final list = ref.watch(notificationsProvider).valueOrNull;
  if (list == null) return 0;
  return list.where((n) => !n.isRead).length;
});

final loyaltyServiceProvider = Provider<LoyaltyService>(
    (ref) => LoyaltyService(ref.watch(apiClientProvider)));

/// Customer-club summary (balance, missions, rewards, codes, history).
/// Claim/redeem replace the whole state with the server response.
class LoyaltyNotifier
    extends StateNotifier<AsyncValue<LoyaltySummary>> {
  LoyaltyNotifier(this._service) : super(const AsyncLoading()) {
    refresh();
  }
  final LoyaltyService _service;

  Future<void> refresh() async {
    try {
      state = AsyncData(await _service.getLoyalty());
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<LoyaltySummary> claimMission(String missionId) async {
    final updated = await _service.claimMission(missionId);
    state = AsyncData(updated);
    return updated;
  }

  Future<LoyaltySummary> redeemReward(String rewardId) async {
    final updated = await _service.redeemReward(rewardId);
    state = AsyncData(updated);
    return updated;
  }
}

final loyaltyProvider = StateNotifierProvider<LoyaltyNotifier,
    AsyncValue<LoyaltySummary>>(
    (ref) => LoyaltyNotifier(ref.watch(loyaltyServiceProvider)));

final blogServiceProvider = Provider<BlogService>(
    (ref) => BlogService(ref.watch(apiClientProvider)));

/// Latest WordPress posts for the Home bottom blog rail.
final blogPostsProvider = FutureProvider<List<BlogPost>>((ref) async {
  return ref.watch(blogServiceProvider).getPosts(perPage: 10);
});

final blogPostProvider =
    FutureProvider.family<BlogPost?, int>((ref, id) async {
  return ref.watch(blogServiceProvider).getPost(id);
});

/// One review this device's user submitted (shown in profile).
/// Server reviews are moderated (approve-only), so pending own
/// reviews are kept locally as well as posted.
class MyReview {
  final int productId;
  final String productName;
  final int rating;
  final String content;
  final String date;

  const MyReview({
    required this.productId,
    this.productName = '',
    this.rating = 0,
    this.content = '',
    this.date = '',
  });

  Map<String, dynamic> toJson() => {
        'product_id': productId,
        'product_name': productName,
        'rating': rating,
        'content': content,
        'date': date,
      };

  factory MyReview.fromJson(Map<String, dynamic> j) => MyReview(
        productId: j['product_id'] is num
            ? (j['product_id'] as num).toInt()
            : int.tryParse('${j['product_id'] ?? ''}') ?? 0,
        productName: (j['product_name'] ?? '').toString(),
        rating: j['rating'] is num
            ? (j['rating'] as num).toInt()
            : int.tryParse('${j['rating'] ?? ''}') ?? 0,
        content: (j['content'] ?? '').toString(),
        date: (j['date'] ?? '').toString(),
      );
}

class MyReviewsNotifier extends StateNotifier<List<MyReview>> {
  MyReviewsNotifier() : super(const []) {
    _restore();
  }

  MyReviewsNotifier.withItems(List<MyReview> items)
      : super(List<MyReview>.from(items));

  static const String _key = 'my_reviews_v1';

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        state = decoded
            .whereType<Map<String, dynamic>>()
            .map(MyReview.fromJson)
            .where((r) => r.productId != 0)
            .toList();
      }
    } catch (e) {
      // Keep the empty list; reviews are best-effort on this device.
      debugLog(e);
    }
  }

  Future<void> record(
      {required int productId,
      required String productName,
      required int rating,
      required String content}) async {
    final now = DateTime.now();
    final item = MyReview(
      productId: productId,
      productName: productName,
      rating: rating,
      content: content,
      date:
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
    );
    state = [item, ...state];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _key, jsonEncode(state.map((e) => e.toJson()).toList()));
    } catch (e) {
      debugLog(e);
    }
  }
}

final myReviewsProvider =
    StateNotifierProvider<MyReviewsNotifier, List<MyReview>>(
        (ref) => MyReviewsNotifier());

/// Favorite product ids, persisted on-device (SharedPreferences).
/// The server only gates the feature via config.favorites.
class FavoritesNotifier extends StateNotifier<Set<int>> {
  FavoritesNotifier() : super(const {}) {
    _restore();
  }

  FavoritesNotifier.withIds(Set<int> ids) : super(Set<int>.from(ids));

  static const String _key = 'favorite_product_ids';

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_key) ?? const [];
      state = raw
          .map(int.tryParse)
          .whereType<int>()
          .where((id) => id != 0)
          .toSet();
    } catch (e) {
      // Keep the empty set; favorites are best-effort on this device.
      debugLog(e);
    }
  }

  Future<void> toggle(int id) async {
    if (id <= 0) return;
    final next = Set<int>.from(state);
    if (!next.add(id)) next.remove(id);
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, next.map((e) => '$e').toList());
    } catch (e) {
      debugLog(e);
    }
  }
}

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, Set<int>>(
        (ref) => FavoritesNotifier());

/// Fresh details for favorited products, in favorite order.
final favoriteProductsProvider = FutureProvider<List<Product>>((ref) async {
  final ids = ref.watch(favoritesProvider);
  final svc = ref.watch(catalogServiceProvider);
  final out = <Product>[];
  for (final id in ids) {
    try {
      final p = await svc.getProduct(id);
      if (p != null) out.add(p);
    } catch (_) {
      // Skip products that fail to load; the rest still show.
    }
  }
  return out;
});

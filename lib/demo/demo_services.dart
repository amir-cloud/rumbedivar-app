import '../config/bundled_config.dart';
import '../core/api_client.dart';
import '../models/auth_result.dart';
import '../models/cart.dart';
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
import '../services/catalog_service.dart';
import '../services/blog_service.dart';
import '../services/checkout_service.dart';
import '../services/loyalty_service.dart';
import '../services/notifications_service.dart';
import '../services/orders_service.dart';
import '../services/store_service.dart';
import 'demo_data.dart';

Future<T> _demoDelay<T>(T value, [int ms = 400]) =>
    Future.delayed(Duration(milliseconds: ms), () => value);

/// In-memory auth — accepts anything, persists demo token via secure storage.
class DemoAuthService extends AuthService {
  DemoAuthService() : super();

  static const String demoToken = 'demo-token';
  static String? _memToken;

  @override
  Future<String?> getToken() async => _memToken;

  @override
  Future<void> saveToken(String token) async {
    _memToken = token;
  }

  @override
  Future<void> clearToken() async {
    _memToken = null;
  }

  @override
  Future<AuthResult> login(String username, String password) async {
    await saveToken(demoToken);
    return _demoDelay(AuthResult(success: true, token: demoToken, user: demoUser));
  }

  @override
  Future<AuthResult> register(String username, String email, String password) async {
    await saveToken(demoToken);
    return _demoDelay(
        AuthResult(success: true, token: demoToken, user: demoUser, isNew: true));
  }

  @override
  Future<User?> getMe() => _demoDelay(demoUser, 200);

  @override
  Future<void> logout() => clearToken();

  @override
  Future<OtpRequestResult> requestOtp(String phone) => _demoDelay(
      const OtpRequestResult(success: true, phone: '09120000000', resendIn: 30));

  @override
  Future<AuthResult> verifyOtp(String phone, String code) async {
    await saveToken(demoToken);
    return _demoDelay(AuthResult(success: true, token: demoToken, user: demoUser));
  }

  @override
  Future<void> deleteAccount() => clearToken();
}

class DemoStoreService extends StoreService {
  DemoStoreService() : super(_NoopApiClientFactory.create());

  @override
  Future<({AppConfig config, LandingData landing, StoreInfo store})> loadBoot(
      {bool force = false}) async {
    // Demo styles/flags come from bundled assets/config.json (same shape
    // as server GET /config); loadBundledConfig falls back to defaults.
    final config = await loadBundledConfig();
    return _demoDelay((config: config, landing: demoLanding, store: demoStore), 300);
  }

  @override
  Future<AppDiscount?> appDiscount(double subtotal) async {
    if (subtotal >= 500000) return _demoDelay(demoDiscount, 200);
    return _demoDelay(null, 200);
  }
}

class DemoCatalogService extends CatalogService {
  DemoCatalogService() : super(_NoopApiClientFactory.create());

  List<Product> _filter(ProductQuery q) {
    var list = List<Product>.from(demoProducts);
    if (q.category != null && q.category!.isNotEmpty) {
      final c = q.category!;
      final catId = int.tryParse(c);
      final match = demoCategories.where((e) =>
          e.slug == c || e.id.toString() == c || e.name == c);
      final ids = <int>{
        ?catId,
        ...match.map((e) => e.id),
      };
      if (c == 'sale') {
        list = list.where((p) => p.onSale).toList();
      } else if (ids.isNotEmpty) {
        list = list.where((p) => p.categoryIds.any(ids.contains)).toList();
      }
    }
    if (q.search != null && q.search!.trim().isNotEmpty) {
      final s = q.search!.trim();
      list = list.where((p) => p.name.contains(s) || p.description.contains(s)).toList();
    }
    if (q.onSale == true) list = list.where((p) => p.onSale).toList();
    if (q.featured == true) list = list.take(6).toList();
    return list;
  }

  @override
  Future<List<Product>> getProducts(ProductQuery q) async {
    final all = _filter(q);
    final start = (q.page - 1) * q.perPage;
    if (start >= all.length) return _demoDelay(const []);
    final end = (start + q.perPage).clamp(0, all.length);
    return _demoDelay(all.sublist(start, end), 350);
  }

  @override
  Future<Product?> getProduct(int id) async {
    try {
      return _demoDelay(demoProducts.firstWhere((p) => p.id == id), 300);
    } catch (_) {
      return _demoDelay(null, 300);
    }
  }

  @override
  Future<List<ProductCategory>> getCategories() =>
      _demoDelay(List<ProductCategory>.from(demoCategories), 300);

  @override
  Future<List<ProductReview>> getReviewsFor(int productId) => _demoDelay(
      demoReviews.where((r) => r.productId == productId).toList(), 250);

  @override
  Future<ProductReview?> submitReview(
      {required int productId, required int rating, required String content}) {
    return _demoDelay(
        ProductReview(
            id: DateTime.now().millisecondsSinceEpoch % 100000,
            productId: productId,
            reviewer: 'کاربر نمایشی',
            rating: rating.toDouble(),
            review: content,
            date: 'امروز'),
        400);
  }

  @override
  Future<List<Map<String, dynamic>>> getAttributeTerms(String slug) =>
      _demoDelay(const []);
}

class DemoCheckoutService extends CheckoutService {
  DemoCheckoutService() : super(_NoopApiClientFactory.create());

  @override
  Future<List<PaymentGateway>> offlineGateways() =>
      _demoDelay(List<PaymentGateway>.from(demoGateways), 250);

  @override
  Future<List<ShippingRate>> calculateShipping(
      Address shipping, List<CartItem> items) =>
      _demoDelay(List<ShippingRate>.from(demoShippingRates), 350);

  @override
  Future<CouponInfo?> validateCoupon(String code) async {
    if (code.trim().toUpperCase() == 'DEMO10') {
      return _demoDelay(const CouponInfo(code: 'DEMO10', amount: 50000, label: 'DEMO10'));
    }
    return _demoDelay(null, 250);
  }

  @override
  Future<PlacedOrder> submit({
    required Address billing,
    required Address shipping,
    required String paymentMethod,
    required List<CartItem> items,
    String? note,
    String? coupon,
    DiscreetDelivery delivery = DiscreetDelivery.locker,
    String? shippingMethod,
    bool useWooCommerceCart = false,
  }) async {
    final total = items.fold<double>(0, (s, i) => s + i.total);
    final id = 9000 + (DateTime.now().millisecondsSinceEpoch % 900);
    return _demoDelay(PlacedOrder(
        id: id, number: '$id', status: 'processing', total: total));
  }
}

class DemoOrdersService extends OrdersService {
  DemoOrdersService() : super(_NoopApiClientFactory.create());

  final List<OrderSummary> _orders = List<OrderSummary>.from(demoOrders);

  @override
  Future<List<OrderSummary>> getOrders() =>
      _demoDelay(List<OrderSummary>.from(_orders), 350);

  @override
  Future<OrderDetail?> getOrder(int id) async {
    if (id == demoOrderDetail.id) return _demoDelay(demoOrderDetail, 300);
    try {
      final s = _orders.firstWhere((o) => o.id == id);
      return _demoDelay(
          OrderDetail(
            id: s.id,
            number: s.number,
            status: s.status,
            total: s.total,
            date: s.date,
            paymentMethod: 'پرداخت در محل (نمایشی)',
            shipping: const OrderAddress(
              firstName: 'کاربر',
              lastName: 'نمایشی',
              phone: '09120000000',
              address1: 'خیابان ولیعصر، پلاک ۱۲، واحد ۳ (نمایشی)',
              city: 'تهران',
              postcode: '1234567890',
              country: 'IR',
            ),
            shipment: OrderShipment(
              status: deriveShipmentStatus(s.status),
              method: 'پست پیشتاز (نمایشی)',
            ),
            transactions: [
              OrderTransaction(
                  type: 'created',
                  date: s.date,
                  amount: s.total,
                  status: s.status,
                  method: 'پرداخت در محل (نمایشی)'),
            ],
          ),
          300);
    } catch (_) {
      return _demoDelay(null, 300);
    }
  }

  @override
  Future<OrderDetail?> setPaymentMethod(int id, String method) => getOrder(id);

  @override
  Future<OrderDetail?> payOrder(int id, {String? paymentMethod}) => getOrder(id);

  @override
  Future<Map<String, String>> getStatuses() =>
      _demoDelay(Map<String, String>.from(demoOrderStatuses), 200);
}

class DemoNotificationsService extends NotificationsService {
  DemoNotificationsService([List<AppNotification>? initial])
      : _notifications =
            List<AppNotification>.from(initial ?? demoNotifications),
        super(_NoopApiClientFactory.create());

  final List<AppNotification> _notifications;

  @override
  Future<List<AppNotification>> getNotifications() =>
      _demoDelay(List<AppNotification>.from(_notifications), 250);

  @override
  Future<void> markRead(int id) async {
    final i = _notifications.indexWhere((n) => n.id == id);
    if (i >= 0) _notifications[i] = _notifications[i].copyWith(isRead: true);
  }

  @override
  Future<void> markAllRead() async {
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
  }
}

/// In-memory customer club mirroring the plugin claim/redeem rules:
/// a mission can be claimed once, a reward needs enough balance and
/// mints a new discount code into «کدهای تخفیف من».
class DemoLoyaltyService extends LoyaltyService {
  DemoLoyaltyService([LoyaltySummary? initial])
      : _balance = initial?.balance ?? 340,
        _lifetime = initial?.lifetimePoints ?? 1020,
        _missions = List<LoyaltyMission>.from(
            initial?.missions ?? demoLoyaltyMissions),
        _codes =
            List<LoyaltyCode>.from(initial?.codes ?? demoLoyaltyCodes),
        _history = List<PointsHistoryEntry>.from(
            initial?.history ?? demoPointsHistory),
        super(_NoopApiClientFactory.create());

  int _balance;
  int _lifetime;
  final List<LoyaltyMission> _missions;
  final List<LoyaltyCode> _codes;
  final List<PointsHistoryEntry> _history;
  int _seq = 100;

  LoyaltySummary _summary() => LoyaltySummary(
        balance: _balance,
        lifetimePoints: _lifetime,
        missions: List<LoyaltyMission>.from(_missions),
        rewards: List<LoyaltyReward>.from(demoLoyaltyRewards),
        codes: List<LoyaltyCode>.from(_codes),
        history: List<PointsHistoryEntry>.from(_history),
      );

  void _push(String type, String title, int points, String reference) {
    _history.insert(
      0,
      PointsHistoryEntry(
        id: ++_seq,
        type: type,
        title: title,
        points: points,
        balanceAfter: _balance,
        date: 'امروز',
        reference: reference,
      ),
    );
  }

  @override
  Future<LoyaltySummary> getLoyalty() => _demoDelay(_summary(), 250);

  @override
  Future<LoyaltySummary> claimMission(String missionId) async {
    final i = _missions.indexWhere((m) => m.id == missionId);
    if (i < 0) {
      throw StateError('ماموریت یافت نشد');
    }
    final mission = _missions[i];
    if (mission.isClaimed) {
      throw StateError('این ماموریت قبلاً دریافت شده است');
    }
    if (!mission.isClaimable) {
      throw StateError('این ماموریت هنوز کامل نشده است');
    }
    _missions[i] = mission.copyWith(status: MissionStatus.claimed);
    _balance += mission.points;
    _lifetime += mission.points;
    _push('mission', mission.title, mission.points, mission.id);
    return _demoDelay(_summary(), 300);
  }

  @override
  Future<LoyaltySummary> redeemReward(String rewardId) async {
    final reward = demoLoyaltyRewards
        .where((r) => r.id == rewardId)
        .firstOrNull;
    if (reward == null) {
      throw StateError('جایزه یافت نشد');
    }
    if (!reward.canAfford(_balance)) {
      throw StateError('امتیاز شما برای دریافت این جایزه کافی نیست');
    }
    _balance -= reward.pointsCost;
    final code = LoyaltyCode(
      id: ++_seq,
      code: 'RBD-${rewardId.toUpperCase()}-DEMO$_seq',
      title: reward.title,
      rewardId: reward.id,
      status: LoyaltyCodeStatus.active,
      claimedAt: 'امروز',
      expiresAt: '',
      amount: reward.amount,
      discountType: reward.discountType,
      freeShipping: reward.freeShipping,
    );
    _codes.insert(0, code);
    final histId = ++_seq;
    _history.insert(
      0,
      PointsHistoryEntry(
        id: histId,
        type: 'redeem',
        title: reward.title,
        points: -reward.pointsCost,
        balanceAfter: _balance,
        date: 'امروز',
        reference: reward.id,
      ),
    );
    return _demoDelay(_summary(), 300);
  }
}

class DemoBlogService extends BlogService {
  DemoBlogService() : super(_NoopApiClientFactory.create());

  @override
  Future<List<BlogPost>> getPosts(
      {int page = 1, int perPage = 10, String? search}) async {
    var list = List<BlogPost>.from(demoBlogPosts);
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim();
      list = list
          .where((p) =>
              p.title.contains(q) ||
              p.excerpt.contains(q) ||
              p.content.contains(q))
          .toList();
    }
    final start = (page - 1) * perPage;
    if (start >= list.length) return _demoDelay(const []);
    final end = (start + perPage).clamp(0, list.length);
    return _demoDelay(list.sublist(start, end), 300);
  }

  @override
  Future<BlogPost?> getPost(int id) async {
    try {
      return _demoDelay(demoBlogPosts.firstWhere((p) => p.id == id), 300);
    } catch (_) {
      return _demoDelay(null, 300);
    }
  }
}

class DemoCustomerService extends CustomerService {
  DemoCustomerService() : super(_NoopApiClientFactory.create());

  @override
  Future<Customer?> getCustomer() => _demoDelay(demoCustomer, 250);

  @override
  Future<Customer?> updateCustomer(Customer c) => _demoDelay(c, 350);
}

// Hide ApiClient construction behind a tiny factory so demo services
// never open a socket; overridden methods never touch [_api].
class _NoopApiClientFactory {
  static ApiClient create() => ApiClient();
}

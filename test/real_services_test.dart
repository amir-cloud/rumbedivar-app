// Real (non-demo) service tests: parsing, unwrapping, error mapping and
// the ApiClient 401-refresh-retry flow, driven by a fake ApiClient /
// MockClient instead of the Demo* services used by widget tests.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rumbedivar/core/api_client.dart';
import 'package:rumbedivar/core/app_error.dart';
import 'package:rumbedivar/models/cart.dart';
import 'package:rumbedivar/models/customer.dart';
import 'package:rumbedivar/models/order.dart';
import 'package:rumbedivar/models/product.dart';
import 'package:rumbedivar/services/auth_service.dart';
import 'package:rumbedivar/services/blog_service.dart';
import 'package:rumbedivar/services/cart_service.dart';
import 'package:rumbedivar/services/catalog_service.dart';
import 'package:rumbedivar/services/checkout_service.dart';
import 'package:rumbedivar/services/notifications_service.dart';
import 'package:rumbedivar/services/orders_service.dart';
import 'package:rumbedivar/services/store_service.dart';

class FakeApiClient extends ApiClient {
  final Map<String, Object?> responses = {};
  final List<String> calls = [];
  Object? Function(String method, String path, Map<String, dynamic>? body)?
      handler;
  String? token;

  Future<dynamic> _run(String method, String path, Map<String, dynamic>? body) async {
    calls.add('$method $path');
    final r = handler?.call(method, path, body) ?? responses['$method $path'];
    if (r is Exception) throw r;
    return r;
  }

  @override
  Future<dynamic> get(String path, {bool auth = true}) => _run('GET', path, null);
  @override
  Future<dynamic> post(String path, Map<String, dynamic>? body, {bool auth = true}) =>
      _run('POST', path, body);
  @override
  Future<dynamic> put(String path, Map<String, dynamic>? body, {bool auth = true}) =>
      _run('PUT', path, body);
  @override
  Future<dynamic> delete(String path, {bool auth = true}) => _run('DELETE', path, null);
  @override
  Future<void> saveToken(String t) async => token = t;
  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> clearToken() async => token = null;
}

void main() {
  group('AuthService (real)', () {
    test('login success saves token and parses user', () async {
      final api = FakeApiClient()
        ..responses['POST /login'] = {
          'success': true,
          'token': 'tok-1',
          'user': {'id': 7, 'username': 'ali'},
        };
      final res = await AuthService(api: api).login('ali', 'pw');
      expect(res.success, isTrue);
      expect(res.token, 'tok-1');
      expect(res.user?.id, 7);
      expect(api.token, 'tok-1');
    });

    test('login failure body surfaces server message', () async {
      final api = FakeApiClient()
        ..responses['POST /login'] = {'success': false, 'message': 'رمز اشتباه است'};
      final res = await AuthService(api: api).login('ali', 'pw');
      expect(res.success, isFalse);
      expect(res.error, 'رمز اشتباه است');
      expect(api.token, isNull);
    });

    test('login rate_limited AppError maps to cooldown message', () async {
      final api = FakeApiClient()
        ..handler = (_, _, _) => throw const AppError('rate_limited', 'slow down', 429);
      final res = await AuthService(api: api).login('ali', 'pw');
      expect(res.success, isFalse);
      expect(res.error, contains('تلاش زیاد'));
    });

    test('verifyOtp success saves token; requestOtp parses cooldown', () async {
      final api = FakeApiClient()
        ..responses['POST /otp/verify'] = {'success': true, 'token': 'otp-tok'}
        ..responses['POST /otp/request'] = {
          'success': true,
          'phone': '09120000000',
          'resend_in': 45,
        };
      final auth = AuthService(api: api);
      final v = await auth.verifyOtp('09120000000', '12345');
      expect(v.success, isTrue);
      expect(api.token, 'otp-tok');
      final o = await auth.requestOtp('09120000000');
      expect(o.success, isTrue);
      expect(o.resendIn, 45);
    });

    test('register registration_disabled maps to disabled message', () async {
      final api = FakeApiClient()
        ..handler = (_, _, _) =>
            throw const AppError('registration_disabled', 'closed', 403);
      final res = await AuthService(api: api).register('u', 'u@x.ir', 'pw');
      expect(res.success, isFalse);
      expect(res.error, contains('ثبت‌نام'));
    });

    test('getMe parses wrapped and flat shapes, null on error', () async {
      final wrapped = FakeApiClient()
        ..responses['GET /me'] = {
          'user': {'id': 3, 'username': 'bob'}
        };
      expect((await AuthService(api: wrapped).getMe())?.id, 3);
      final flat = FakeApiClient()
        ..responses['GET /me'] = {'id': 4, 'username': 'eve'};
      expect((await AuthService(api: flat).getMe())?.id, 4);
      final broken = FakeApiClient()
        ..handler = (_, _, _) => throw const AppError('unauthorized', 'x', 401);
      expect(await AuthService(api: broken).getMe(), isNull);
    });
  });

  group('CatalogService (real)', () {
    test('getProducts unwraps data wrapper, drops id=0, encodes query', () async {
      final api = FakeApiClient()
        ..handler = (m, p, b) => p.startsWith('/products?')
            ? {
                'data': [
                  {'id': 1, 'name': 'کرم', 'price': '100'},
                  {'id': 0, 'name': 'ghost'},
                ],
              }
            : null;
      final list = await CatalogService(api)
          .getProducts(const ProductQuery(search: 'کرم'));
      expect(list.map((p) => p.id), [1]);
      expect(api.calls.single, contains('search='));
    });

    test('getProduct unwraps data; categories read image.src', () async {
      final api = FakeApiClient()
        ..responses['GET /products/9'] = {
          'data': {'id': 9, 'name': 'x'}
        }
        ..responses['GET /products/categories'] = {
          'categories': [
            {
              'id': 2,
              'name': 'cat',
              'image': {'src': 'http://img/c.png'}
            }
          ],
        };
      final svc = CatalogService(api);
      expect((await svc.getProduct(9))?.name, 'x');
      final cats = await svc.getCategories();
      expect(cats.single.image, 'http://img/c.png');
    });

    test('getReviewsFor drops foreign products; submitReview unwraps', () async {
      final api = FakeApiClient()
        ..handler = (m, p, b) {
          if (p.startsWith('/reviews?')) {
            return [
              {'id': 1, 'product_id': 5, 'review': 'good'},
              {'id': 2, 'product_id': 6, 'review': 'other'},
              {'id': 3, 'review': 'no-product-field'},
            ];
          }
          return {
            'review': {'id': 42, 'product_id': 5, 'rating': 4}
          };
        };
      final svc = CatalogService(api);
      final reviews = await svc.getReviewsFor(5);
      expect(reviews.map((r) => r.id), [1, 3]);
      final created = await svc.submitReview(productId: 5, rating: 4, content: 'خوب');
      expect(created?.id, 42);
      expect(api.calls.last, 'POST /reviews');
    });
  });

  group('CheckoutService (real)', () {
    const addr = Address(firstName: 'A', address: 'street', city: 'تهران');
    final items = [CartItem.fromProduct(const Product(id: 1, name: 'p', price: '1000'))];

    test('offlineGateways keeps only enabled offline methods', () async {
      final api = FakeApiClient()
        ..responses['GET /payment-gateways'] = {
          'gateways': [
            {'id': 'cod', 'title': 'COD', 'enabled': true},
            {'id': 'zibal', 'title': 'Online', 'enabled': true},
            {'id': 'bacs', 'title': 'Card', 'enabled': false},
            {'id': 'cheque', 'title': 'Cheque'},
          ],
        };
      final list = await CheckoutService(api).offlineGateways();
      expect(list.map((g) => g.id), ['cod', 'cheque']);
    });

    test('calculateShipping parses rates wrapper', () async {
      final api = FakeApiClient()
        ..responses['POST /shipping/calculate'] = {
          'rates': [
            {'id': 'flat', 'label': 'پست', 'cost': 25000},
          ],
        };
      final rates = await CheckoutService(api).calculateShipping(addr, items);
      expect(rates.single.cost, 25000);
      expect(rates.single.label, 'پست');
    });

    test('validateCoupon parses nested coupon; empty code short-circuits', () async {
      final api = FakeApiClient()
        ..handler = (_, p, _) => p.contains('SAVE10')
            ? {
                'coupon': {'amount': 5000, 'code': 'SAVE10'}
              }
            : null;
      final svc = CheckoutService(api);
      expect((await svc.validateCoupon('SAVE10'))?.amount, 5000);
      expect(await svc.validateCoupon('  '), isNull);
      expect(api.calls.length, 1);
    });

    test('submit sends discreet delivery; non-map reply throws', () async {
      Map<String, dynamic>? sent;
      final api = FakeApiClient()
        ..handler = (m, p, b) {
          sent = b;
          return {
            'order': {'id': 77, 'number': '77', 'status': 'pending', 'total': '1000'}
          };
        };
      final svc = CheckoutService(api);
      final placed = await svc.submit(
        billing: addr,
        shipping: addr,
        paymentMethod: 'cod',
        items: items,
        delivery: DiscreetDelivery.courierNoLogo,
      );
      expect(placed.id, 77);
      expect(sent?['is_app_order'], isTrue);
      expect(sent?['delivery_method'], 'courier_no_logo');

      await svc.submit(
        billing: addr,
        shipping: addr,
        paymentMethod: 'cod',
        items: items,
        useWooCommerceCart: true,
      );
      expect(sent?['use_wc_cart'], isTrue);
      expect(sent?.containsKey('items'), isFalse);

      final bad = FakeApiClient()..handler = (_, _, _) => 'garbage';
      await expectLater(
        CheckoutService(bad).submit(
            billing: addr, shipping: addr, paymentMethod: 'cod', items: items),
        throwsA(isA<AppError>()),
      );
    });
  });

  group('WooCommerceCartService (real)', () {
    test('parses cart and syncs normalized item payloads', () async {
      final api = FakeApiClient()
        ..handler = (method, path, body) {
          if (method == 'GET' && path == '/cart') {
            return {
              'cart': {
                'items': [
                  {
                    'key': 'server-key',
                    'product_id': 12,
                    'price': '45',
                    'quantity': 2,
                  },
                ],
              },
            };
          }
          expect(method, 'POST');
          expect(path, '/cart/sync');
          expect(body?['items'], [
            {'product_id': 12, 'quantity': 2}
          ]);
          return {
            'cart': {
              'items': [
                {
                  'key': 'server-key',
                  'product_id': 12,
                  'price': '45',
                  'quantity': 2,
                },
              ],
            },
          };
        };
      final service = WooCommerceCartService(api);
      final remote = await service.getCart();
      expect(remote.single.cartItemKey, 'server-key');
      final synced = await service.syncCart(remote);
      expect(synced.single.unitPrice, 45);
      expect(api.calls, ['GET /cart', 'POST /cart/sync']);
    });
  });

  group('OrdersService + CustomerService (real)', () {
    test('getOrders unwraps and drops id=0; getOrder parses', () async {
      final api = FakeApiClient()
        ..responses['GET /orders'] = {
          'orders': [
            {'id': 11, 'number': '11'},
            {'id': 0},
          ],
        }
        ..responses['GET /orders/11'] = {'id': 11, 'number': '11', 'status': 'processing'};
      final svc = OrdersService(api);
      expect((await svc.getOrders()).map((o) => o.id), [11]);
      expect((await svc.getOrder(11))?.status, 'processing');
    });

    test('getStatuses accepts plain and labeled maps', () async {
      final plain = FakeApiClient()
        ..responses['GET /orders/statuses'] = {
          'data': {'processing': 'در حال پردازش'}
        };
      expect((await OrdersService(plain).getStatuses())['processing'], 'در حال پردازش');
      final labeled = FakeApiClient()
        ..responses['GET /orders/statuses'] = {
          'on-hold': {'label': 'در انتظار بررسی'}
        };
      expect((await OrdersService(labeled).getStatuses())['on-hold'], 'در انتظار بررسی');
    });

    test('payOrder/setPaymentMethod unwrap order wrapper', () async {
      final api = FakeApiClient()
        ..handler = (_, _, _) => {
              'order': {'id': 5, 'status': 'processing'}
            };
      final svc = OrdersService(api);
      expect((await svc.payOrder(5))?.id, 5);
      expect((await svc.setPaymentMethod(5, 'cod'))?.id, 5);
      expect(api.calls, containsAllInOrder(['POST /orders/5/pay', 'POST /orders/5/payment']));
    });

    test('customer get/update/delete go through /customer', () async {
      final api = FakeApiClient()
        ..handler = (_, _, _) => {
              'id': 1,
              'first_name': 'A',
              'billing': {'email': 'a@x.ir'},
            };
      final svc = CustomerService(api);
      expect((await svc.getCustomer())?.id, 1);
      await svc.updateCustomer(const Customer(id: 1));
      await svc.deleteAccount();
      expect(
          api.calls,
          containsAllInOrder(
              ['GET /customer', 'PUT /customer', 'DELETE /customer']));
    });
  });

  group('StoreService + BlogService + NotificationsService (real)', () {
    test('loadBoot parses triple; AppError falls back to defaults', () async {
      final api = FakeApiClient()
        ..responses['GET /store'] = {
          'currency_symbol': '﷼',
          'max_quantity_per_item': 5,
        }
        ..responses['GET /config'] = {'enable_registration': false}
        ..responses['GET /landing'] = {'success': true};
      final boot = await StoreService(api).loadBoot();
      expect(boot.store.currencySymbol, '﷼');
      expect(boot.store.maxQuantityPerItem, 5);
      expect(boot.config.enableRegistration, isFalse);

      final down = FakeApiClient()
        ..handler = (_, _, _) => throw const AppError('network', 'off');
      final fallback = await StoreService(down).loadBoot();
      expect(fallback.store.currencySymbol, 'تومان');
      expect(fallback.config.enableRegistration, isTrue);
    });

    test('appDiscount parses and nulls on error', () async {
      final api = FakeApiClient()
        ..responses['GET /ordering/app-discount?subtotal=100.0'] = {
          'amount': 10,
          'label': 'App',
        };
      expect((await StoreService(api).appDiscount(100))?.amount, 10);
      final down = FakeApiClient()
        ..handler = (_, _, _) => throw const AppError('network', 'off');
      expect(await StoreService(down).appDiscount(100), isNull);
    });

    test('blog list search param + parse; post detail', () async {
      final api = FakeApiClient()
        ..handler = (m, p, b) => p.startsWith('/blog?')
            ? {
                'posts': [
                  {'id': 8, 'title': 'T'}
                ]
              }
            : {'id': 8, 'title': 'T', 'content': 'C'};
      final svc = BlogService(api);
      expect((await svc.getPosts(search: 'سلام')).single.id, 8);
      expect(api.calls.first, contains('search='));
      expect((await svc.getPost(8))?.content, 'C');
    });

    test('notifications parse/filter; read endpoints hit right paths', () async {
      final api = FakeApiClient()
        ..handler = (m, p, b) => p == '/notifications'
            ? {
                'notifications': [
                  {'id': 1, 'title': 'a', 'is_read': 0},
                  {'id': 0, 'title': 'ghost'},
                ]
              }
            : {'success': true};
      final svc = NotificationsService(api);
      final list = await svc.getNotifications();
      expect(list.map((n) => n.id), [1]);
      await svc.markRead(1);
      await svc.markAllRead();
      expect(
          api.calls,
          containsAllInOrder([
            'GET /notifications',
            'POST /notifications/1/read',
            'POST /notifications/read-all',
          ]));
    });
  });

  group('ApiClient (real HTTP + secure storage mock)', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final store = <String, String>{};

    setUp(() {
      store.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
        (call) async {
          final args = (call.arguments as Map?) ?? {};
          final key = args['key'] as String?;
          switch (call.method) {
            case 'read':
              return key == null ? null : store[key];
            case 'readAll':
              return store;
            case 'write':
              if (key != null) store[key] = args['value'] as String;
              return null;
            case 'delete':
              if (key != null) store.remove(key);
              return null;
            case 'deleteAll':
              store.clear();
              return null;
            case 'containsKey':
              return store.containsKey(key);
            default:
              return null;
          }
        },
      );
    });

    test('injects bearer header and decodes success body', () async {
      String? seenAuth;
      final client = ApiClient(
        httpClient: MockClient((req) async {
          seenAuth = req.headers['Authorization'];
          return http.Response(jsonEncode({'data': [1, 2]}), 200);
        }),
      );
      await client.saveToken('tok-A');
      final body = await client.get('/products');
      expect((body as Map)['data'], [1, 2]);
      expect(seenAuth, 'Bearer tok-A');
    });

    test('persists WooCommerce session cookie for subsequent cart calls',
        () async {
      final seenCookies = <String?>[];
      final client = ApiClient(
        httpClient: MockClient((req) async {
          seenCookies.add(req.headers['Cookie']);
          if (req.url.path.endsWith('/cart/sync')) {
            return http.Response(
              jsonEncode({'cart': {'items': []}}),
              200,
              headers: {
                'set-cookie':
                    'wp_woocommerce_session_abc=session-value; path=/; HttpOnly',
              },
            );
          }
          return http.Response(jsonEncode({'cart': {'items': []}}), 200);
        }),
      );
      await client.post('/cart/sync', {'items': []});
      await client.get('/cart');

      expect(seenCookies, [null, 'wp_woocommerce_session_abc=session-value']);
    });

    test('401 refreshes once and retries with the new token', () async {
      final authHeaders = <String?>[];
      var productCalls = 0;
      final client = ApiClient(
        httpClient: MockClient((req) async {
          authHeaders.add(req.headers['Authorization']);
          if (req.url.path.endsWith('/refresh')) {
            return http.Response(jsonEncode({'token': 'new-tok'}), 200);
          }
          productCalls++;
          if (productCalls == 1) {
            return http.Response(jsonEncode({'message': 'expired'}), 401);
          }
          return http.Response(jsonEncode({'ok': true}), 200);
        }),
      );
      await client.saveToken('old-tok');
      final body = await client.get('/products');
      expect((body as Map)['ok'], isTrue);
      expect(authHeaders,
          ['Bearer old-tok', 'Bearer old-tok', 'Bearer new-tok']);
      expect(await client.readToken(), 'new-tok');
    });

    test('401 with failing refresh surfaces unauthorized AppError', () async {
      final client = ApiClient(
        httpClient: MockClient((req) async =>
            http.Response(jsonEncode({'message': 'nope'}), 401)),
      );
      await client.saveToken('dead');
      await expectLater(
        client.get('/me'),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'unauthorized')),
      );
    });

    test('error status maps code/message (429 rate_limited, 403 disabled)', () async {
      ApiClient responding(int status, Map<String, dynamic> body) => ApiClient(
            httpClient:
                MockClient((_) async => http.Response(jsonEncode(body), status)),
          );
      await expectLater(
        responding(429, {'code': 'rate_limited', 'message': 'slow'}).get('/x'),
        throwsA(isA<AppError>()
            .having((e) => e.code, 'code', 'rate_limited')
            .having((e) => e.statusCode, 'status', 429)),
      );
      await expectLater(
        responding(403, {'code': 'endpoint_disabled', 'message': 'off'}).get('/x'),
        throwsA(isA<AppError>()
            .having((e) => e.code, 'code', 'endpoint_disabled')
            .having((e) => e.isDisabled, 'disabled', isTrue)),
      );
    });
  });
}

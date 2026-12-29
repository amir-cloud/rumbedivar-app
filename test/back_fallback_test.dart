// System-back fallback for top-level detail pages reached as the first
// route (deep link / go): back lands on the parent page instead of
// exiting the app. Also covers login -> register push/pop.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rumbedivar/core/router_support.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/main.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/screens/catalog_page.dart';
import 'package:rumbedivar/screens/login_page.dart';
import 'package:rumbedivar/screens/order_detail_page.dart';
import 'package:rumbedivar/screens/orders_page.dart';
import 'package:rumbedivar/screens/product_detail_page.dart';
import 'package:rumbedivar/screens/register_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    final store = <String, String>{};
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

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    try {
      final loader = FontLoader('IRANSans')
        ..addFont(rootBundle.load('assets/fonts/IRANSans-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/IRANSans-Medium.ttf'))
        ..addFont(rootBundle.load('assets/fonts/IRANSans-Bold.ttf'));
      await loader.load();
    } catch (_) {}
  });

  Future<void> pumpFrames(WidgetTester tester, [int n = 15]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<GoRouter> pumpAt(WidgetTester tester, String location,
      {bool loggedIn = true}) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);

    final authState = AuthState(DemoAuthService())
      ..markReady(token: loggedIn ? DemoAuthService.demoToken : null);
    final router = createRouter(authState, initialLocation: location);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(DemoAuthService()),
          catalogServiceProvider.overrideWithValue(DemoCatalogService()),
          checkoutServiceProvider.overrideWithValue(DemoCheckoutService()),
          ordersServiceProvider.overrideWithValue(DemoOrdersService()),
          customerServiceProvider.overrideWithValue(DemoCustomerService()),
          storeServiceProvider.overrideWithValue(DemoStoreService()),
          notificationsServiceProvider
              .overrideWithValue(DemoNotificationsService()),
          blogServiceProvider.overrideWithValue(DemoBlogService()),
        ],
        child: MainApp(router: router),
      ),
    );
    await pumpFrames(tester);
    return router;
  }

  Future<void> pressBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pump();
    await pumpFrames(tester, 5);
  }

  testWidgets('product detail direct entry: system back lands on catalog',
      (tester) async {
    await pumpAt(tester, '/product/101');
    expect(find.byType(ProductDetailPage), findsOneWidget);

    await pressBack(tester);
    expect(find.byType(ProductDetailPage), findsNothing);
    expect(find.byType(CatalogPage), findsOneWidget);
  });

  testWidgets('order detail direct entry: system back lands on orders',
      (tester) async {
    await pumpAt(tester, '/orders/9001');
    expect(find.byType(OrderDetailPage), findsOneWidget);

    await pressBack(tester);
    expect(find.byType(OrderDetailPage), findsNothing);
    expect(find.byType(OrdersPage), findsOneWidget);
  });

  testWidgets('login -> register (push): system back returns to login',
      (tester) async {
    await pumpAt(tester, '/login', loggedIn: false);
    expect(find.byType(LoginPage), findsOneWidget);

    await tester.tap(find.text('ایجاد حساب کاربری'));
    await pumpFrames(tester);
    expect(find.byType(RegisterPage), findsOneWidget);

    await pressBack(tester);
    expect(find.byType(RegisterPage), findsNothing);
    expect(find.byType(LoginPage), findsOneWidget);
  });
}

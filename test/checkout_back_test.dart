// Checkout back navigation: the page is pushed from the cart so system
// back pops to the cart; direct-go entry (empty stack) falls back to the
// cart instead of exiting the app. Regression for "back exits app on
// checkout".
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rumbedivar/core/router_support.dart';
import 'package:rumbedivar/demo/demo_data.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/main.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/providers/cart_provider.dart';
import 'package:rumbedivar/screens/cart_page.dart';
import 'package:rumbedivar/screens/checkout_page.dart';
import 'package:rumbedivar/screens/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // CartNotifier persists to secure storage; without a channel mock the
    // platform call never completes in widget tests (cart stays unloaded).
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

  Future<GoRouter> pumpAt(WidgetTester tester, String location) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);

    final authState = AuthState(DemoAuthService())
      ..markReady(token: DemoAuthService.demoToken);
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

  testWidgets('direct-go entry: system back lands on cart, not app exit',
      (tester) async {
    await pumpAt(tester, '/checkout');
    expect(find.byType(CheckoutPage), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsWidgets);

    await pressBack(tester);
    expect(find.byType(CheckoutPage), findsNothing);
    expect(find.byType(CartPage), findsOneWidget);
  });

  testWidgets('cart -> checkout (push): app-bar back and system back pop to cart',
      (tester) async {
    final router = await pumpAt(tester, '/home');
    expect(find.byType(HomePage), findsOneWidget);

    // Seed a non-empty cart, then go through the real cart button.
    final container =
        ProviderScope.containerOf(tester.element(find.byType(HomePage)));
    await container.read(cartProvider.notifier).add(demoProducts.first);
    router.go('/cart');
    await pumpFrames(tester);
    expect(find.byType(CartPage), findsOneWidget);

    await tester.tap(find.text('ادامه به تسویه'));
    await pumpFrames(tester);
    expect(find.byType(CheckoutPage), findsOneWidget);

    // App-bar back button pops to the cart.
    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await pumpFrames(tester);
    expect(find.byType(CheckoutPage), findsNothing);
    expect(find.byType(CartPage), findsOneWidget);

    // Again via the checkout button, then system back.
    await tester.tap(find.text('ادامه به تسویه'));
    await pumpFrames(tester);
    expect(find.byType(CheckoutPage), findsOneWidget);

    await pressBack(tester);
    expect(find.byType(CheckoutPage), findsNothing);
    expect(find.byType(CartPage), findsOneWidget);
  });
}

// Screenshot harness: renders every page with demo (offline test) data at a
// phone size and writes golden PNGs under test/<SHOT_DIR>/.
//
// Run (regenerate):
//   demo mode: flutter test test/screenshot_pages_test.dart --dart-define=DEMO_MODE=true --update-goldens
//   prod mode: flutter test test/screenshot_pages_test.dart --dart-define=SHOT_DIR=screenshots_prod --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rumbedivar/core/router_support.dart';
import 'package:rumbedivar/demo/demo_data.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/main.dart';
import 'package:rumbedivar/models/product.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/providers/cart_provider.dart';
import 'package:rumbedivar/screens/discreet_checkout_page.dart';
import 'package:rumbedivar/screens/home_page.dart';
import 'package:rumbedivar/widgets/button_styles/styled_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _size = Size(390, 844); // logical phone size; physical = x2 below

List<Override> _demoOverrides() => [
      authServiceProvider.overrideWithValue(DemoAuthService()),
      storeServiceProvider.overrideWithValue(DemoStoreService()),
      catalogServiceProvider.overrideWithValue(DemoCatalogService()),
      checkoutServiceProvider.overrideWithValue(DemoCheckoutService()),
      ordersServiceProvider.overrideWithValue(DemoOrdersService()),
      customerServiceProvider.overrideWithValue(DemoCustomerService()),
    ];

/// Advance fake time in steps (demo services use Future.delayed). Avoids
/// pumpAndSettle, which never settles on the infinitely-animating brand
/// background used by splash/onboarding/auth pages.
Future<void> _pumpFrames(WidgetTester tester, {int frames = 18}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

const _shotDir =
    String.fromEnvironment('SHOT_DIR', defaultValue: 'screenshots');

Future<void> _shot(WidgetTester tester, String name) async {
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('$_shotDir/$name.png'),
  );
}

Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  required String location,
  required bool loggedIn,
  ProviderContainer? container,
}) async {
  tester.view.devicePixelRatio = 2.0;
  tester.view.physicalSize = Size(_size.width * 2, _size.height * 2);
  addTearDown(tester.view.reset);

  final authState = AuthState(DemoAuthService())
    ..markReady(token: loggedIn ? DemoAuthService.demoToken : null);
  final router = createRouter(authState, initialLocation: location);

  final scope = container != null
      ? UncontrolledProviderScope(
          container: container,
          child: MainApp(router: router),
        )
      : ProviderScope(
          overrides: _demoOverrides(),
          child: MainApp(router: router),
        );
  await tester.pumpWidget(scope);
  await tester.pump();
  return router;
}

Future<ProviderContainer> _seededCartContainer(WidgetTester tester) async {
  final container = ProviderContainer(overrides: _demoOverrides());
  addTearDown(container.dispose);
  // Secure-storage channel futures never complete inside the fake-async
  // zone, so seed the cart in real async.
  await tester.runAsync(() async {
    final notifier = container.read(cartProvider.notifier);
    // Cart prices parse Latin digits only; demo display prices use Persian
    // digits, so seed with numeric-priced clones of the demo products.
    Product numericClone(int i) {
      final p = demoProducts[i];
      return Product(
        id: p.id,
        name: p.name,
        image: p.image,
        price: '189000',
        salePrice: '189000',
        inStock: true,
      );
    }

    await notifier.add(numericClone(0), qty: 2);
    await notifier.add(numericClone(2));
  });
  return container;
}

Future<void> _loadFonts() async {
  final loader = FontLoader('IRANSans')
    ..addFont(rootBundle.load('assets/fonts/IRANSans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/IRANSans-Medium.ttf'))
    ..addFont(rootBundle.load('assets/fonts/IRANSans-Bold.ttf'));
  await loader.load();

  // Golden tests do not load the Material icon font (icons render as tofu).
  // Load it from the SDK so screenshots show real icons.
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    for (final rel in const [
      'bin/cache/artifacts/material_fonts/materialicons-regular.otf',
      'bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]) {
      final file = File('$flutterRoot/$rel');
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final icons = FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(bytes)));
        await icons.load();
        break;
      }
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Golden comparisons only make sense with the capture flags; without
  // them (plain `flutter test`) skip instead of failing on mode mismatch.
  const shotsEnabled = bool.fromEnvironment('DEMO_MODE') ||
      String.fromEnvironment('SHOT_DIR') != '';
  if (!shotsEnabled) {
    testWidgets('screenshots (pass capture flags to run)', (_) async {},
        skip: true);
    return;
  }

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    try {
      await _loadFonts();
    } catch (_) {
      // Fall back to the test Ahem font; PNGs still render layout/colors.
    }
  });

  testWidgets('splash', (tester) async {
    await _pumpApp(tester, location: '/splash', loggedIn: true);
    await _pumpFrames(tester, frames: 10); // still before the 2s auto-nav
    // Asset decode completes on the real event loop, not fake time.
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 400)));
    await tester.pump();
    expect(find.byType(HomePage), findsNothing);
    await _shot(tester, '01_splash');
    // Let the 2s splash timer fire + auto-navigation complete so no timer
    // is left pending at test teardown.
    await _pumpFrames(tester, frames: 35);
  });

  testWidgets('onboarding slides', (tester) async {
    final router = await _pumpApp(tester, location: '/onboarding', loggedIn: false);
    await _pumpFrames(tester);
    // Cold start: the empty-slides branch auto-finishes to /login before the
    // 300ms demo boot lands. Boot is cached now, so re-enter the route.
    router.go('/onboarding');
    await _pumpFrames(tester, frames: 4);
    expect(find.text(demoLanding.onboardingSlides.first.title), findsOneWidget);
    await _shot(tester, '02_onboarding_1');

    await tester.tap(find.byType(StyledButton).first);
    await _pumpFrames(tester, frames: 8);
    await _shot(tester, '02_onboarding_2');

    await tester.tap(find.byType(StyledButton).first);
    await _pumpFrames(tester, frames: 8);
    await _shot(tester, '02_onboarding_3');
  });

  testWidgets('login', (tester) async {
    await _pumpApp(tester, location: '/login', loggedIn: false);
    await _pumpFrames(tester);
    await _shot(tester, '03_login');
  });

  testWidgets('register', (tester) async {
    await _pumpApp(tester, location: '/register', loggedIn: false);
    await _pumpFrames(tester);
    await _shot(tester, '04_register');
  });

  testWidgets('otp login + code entry', (tester) async {
    await _pumpApp(tester, location: '/otp', loggedIn: false);
    await _pumpFrames(tester);
    await _shot(tester, '05_otp');

    final phoneField = find.byType(TextField).first;
    await tester.enterText(phoneField, '09120000000');
    await tester.tap(find.byType(StyledButton).first);
    await _pumpFrames(tester, frames: 12);
    await _shot(tester, '05_otp_code');
  });

  testWidgets('home', (tester) async {
    await _pumpApp(tester, location: '/home', loggedIn: true);
    await _pumpFrames(tester);
    expect(find.textContaining(demoUser.displayName), findsOneWidget);
    await _shot(tester, '06_home');
  });

  testWidgets('catalog (categories)', (tester) async {
    await _pumpApp(tester, location: '/catalog', loggedIn: true);
    await _pumpFrames(tester);
    expect(find.text(demoCategories.first.name), findsOneWidget);
    await _shot(tester, '07_catalog');
  });

  testWidgets('category products (via catalog tap)', (tester) async {
    final router = await _pumpApp(tester, location: '/catalog', loggedIn: true);
    await _pumpFrames(tester);
    router.go('/category/${demoCategories.first.id}',
        extra: demoCategories.first.name);
    await _pumpFrames(tester);
    expect(router.routeInformationProvider.value.uri.path,
        startsWith('/category/'));
    expect(find.text(demoProducts.first.name), findsWidgets);
    await _shot(tester, '08_category_products');
  });

  testWidgets('search results', (tester) async {
    await _pumpApp(tester, location: '/search', loggedIn: true);
    await _pumpFrames(tester, frames: 5);
    final query = demoProducts.first.name.split(' ').first;
    await tester.enterText(find.byType(TextField).first, query);
    await _pumpFrames(tester, frames: 15); // 500ms debounce + 350ms fetch
    expect(find.text(demoProducts.first.name), findsWidgets);
    await _shot(tester, '09_search_results');
  });

  testWidgets('product detail', (tester) async {
    await _pumpApp(tester, location: '/product/101', loggedIn: true);
    await _pumpFrames(tester);
    expect(find.text(demoProducts.first.name), findsWidgets);
    await _shot(tester, '10_product_detail');
  });

  testWidgets('cart (empty)', (tester) async {
    await _pumpApp(tester, location: '/cart', loggedIn: true);
    await _pumpFrames(tester);
    await _shot(tester, '11_cart_empty');
  });

  testWidgets('cart (filled)', (tester) async {
    final container = await _seededCartContainer(tester);
    await _pumpApp(tester, location: '/cart', loggedIn: true, container: container);
    await _pumpFrames(tester);
    expect(find.text(demoProducts.first.name), findsWidgets);
    await _shot(tester, '12_cart_filled');
  });

  testWidgets('checkout (filled form, scrolled)', (tester) async {
    final container = await _seededCartContainer(tester);
    await _pumpApp(tester, location: '/checkout', loggedIn: true, container: container);
    await _pumpFrames(tester);

    final fields = find.byType(TextFormField);
    const values = [
      'Sara', 'Test', '09120000000', 'sara@example.com', 'Valiasr Street 12',
      'Tehran', '1234567890', 'Tehran', 'IR',
    ];
    for (var i = 0; i < values.length; i++) {
      await tester.enterText(fields.at(i), values[i]);
    }
    await _pumpFrames(tester, frames: 6);

    await tester.drag(find.byType(ListView).first, const Offset(0, -420));
    await _pumpFrames(tester, frames: 8);
    await _shot(tester, '13_checkout');
  });

  testWidgets('orders list', (tester) async {
    await _pumpApp(tester, location: '/orders', loggedIn: true);
    await _pumpFrames(tester);
    // Default tab is «جاری»; demoOrders.first (completed) sits in the
    // delivered tab, so assert on a current order instead.
    expect(find.textContaining('9002'), findsWidgets);
    expect(find.textContaining('جاری'), findsWidgets);
    await _shot(tester, '14_orders');
  });

  testWidgets('order detail', (tester) async {
    await _pumpApp(tester, location: '/orders/9001', loggedIn: true);
    await _pumpFrames(tester);
    await _shot(tester, '15_order_detail');
  });

  testWidgets('profile', (tester) async {
    await _pumpApp(tester, location: '/profile', loggedIn: true);
    await _pumpFrames(tester);
    expect(find.textContaining(demoCustomer.email), findsWidgets);
    await _shot(tester, '16_profile');
  });

  testWidgets('discreet checkout (unrouted page)', (tester) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = Size(_size.width * 2, _size.height * 2);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('fa', 'IR'),
        supportedLocales: const [Locale('fa', 'IR'), Locale('en', 'US')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'IRANSans',
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFC30960),
            brightness: Brightness.light,
          ),
        ),
        home: const DiscreetCheckoutPage(),
      ),
    );
    await tester.pump();
    await _pumpFrames(tester, frames: 5);
    await _shot(tester, '17_discreet_checkout');
  });
}


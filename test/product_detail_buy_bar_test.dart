import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/providers/cart_provider.dart';
import 'package:rumbedivar/models/order.dart';
import 'package:rumbedivar/models/product.dart';
import 'package:rumbedivar/models/store_config.dart';
import 'package:rumbedivar/screens/favorites_page.dart';
import 'package:rumbedivar/screens/product_detail_page.dart';
import 'package:rumbedivar/widgets/button_styles/styled_button.dart';
import 'package:rumbedivar/widgets/home_product_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpFavoritesPage(WidgetTester tester, Set<int> ids) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        catalogServiceProvider.overrideWithValue(DemoCatalogService()),
        storeServiceProvider.overrideWithValue(DemoStoreService()),
        favoritesProvider
            .overrideWith((ref) => FavoritesNotifier.withIds(ids)),
      ],
      child: const MaterialApp(home: FavoritesPage()),
    ),
  );
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    try {
      final loader = FontLoader('IRANSans')
        ..addFont(rootBundle.load('assets/fonts/IRANSans-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/IRANSans-Medium.ttf'))
        ..addFont(rootBundle.load('assets/fonts/IRANSans-Bold.ttf'));
      await loader.load();
    } catch (_) {}
    // Cart persists to secure storage; without a handler the write
    // (and therefore _addToCart) never completes in tests.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (call) async => null,
    );
  });

  test('FavoritesConfig parses defaults and overrides', () {
    final missing = FavoritesConfig.fromJson(const {});
    expect(missing.enabled, isTrue);
    expect(missing.title, 'محصولات مورد علاقه');

    final off = FavoritesConfig.fromJson(const {
      'favorites': {'enabled': 0, 'title': 'علاقه‌مندی‌های من'},
    });
    expect(off.enabled, isFalse);
    expect(off.displayTitle, 'علاقه‌مندی‌های من');
  });

  test('PaymentGateway.fromJson parses description (tags stripped)', () {
    final g = PaymentGateway.fromJson(const {
      'id': 'cod',
      'title': 'پرداخت در محل',
      'description': '<p>پرداخت هنگام تحویل</p>',
      'enabled': true,
    });
    expect(g.id, 'cod');
    expect(g.description, 'پرداخت هنگام تحویل');
    expect(g.isOffline, isTrue);
  });

  testWidgets('sticky buy bar: big add-to-cart (3/4) + price quarter',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(DemoAuthService()),
          catalogServiceProvider.overrideWithValue(DemoCatalogService()),
          storeServiceProvider.overrideWithValue(DemoStoreService()),
        ],
        child: const MaterialApp(home: ProductDetailPage(id: 101)),
      ),
    );
    // Demo product/reviews resolve after ~300ms delays.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Only the sticky bottom-bar add-to-cart button exists (the
    // in-page cart box has no button anymore).
    expect(find.text('افزودن به سبد خرید'), findsOneWidget);

    // The sticky bar's button (last StyledButton) spans most of the width.
    final buttons = tester.widgetList<StyledButton>(
      find.byType(StyledButton),
    );
    expect(buttons, isNotEmpty);
    final stickyButtonSize = tester.getSize(find.byType(StyledButton).last);
    expect(stickyButtonSize.width, greaterThan(400));
    // Captured now: after adding, this button is replaced by a stepper.
    final stickyButtonTop =
        tester.getTopLeft(find.byType(StyledButton).last).dy;

    // Discount percent badge(s) are shown (gallery, cart box, sticky bar).
    expect(find.text('٪24'), findsWidgets);
    expect(find.text('فروش ویژه فعال'), findsNothing);

    // In the sticky bar the badge sits beside the old price (same line).
    final stickyBadgeTop = tester.getTopLeft(find.text('٪24').last).dy;
    final stickyOldTop = tester.getTopLeft(find.text('۲۴۹٬۰۰۰').last).dy;
    expect((stickyBadgeTop - stickyOldTop).abs(), lessThan(6));

    // Old prices use the thin hairline strike.
    expect(find.byType(ThinStrikeText), findsWidgets);

    // Main price is extra bold and black, with the currency word beside it.
    final price = tester.widget<Text>(find.text('تومان ۱۸۹٬۰۰۰').first);
    expect(price.style!.fontWeight, FontWeight.w900);
    expect(price.style!.color, Colors.black);

    // Tapping the sticky add button shows a success toast above the buy
    // buttons, with an inline go-to-cart action.
    await tester.tap(find.byType(StyledButton).last);
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('به سبد اضافه شد'), findsOneWidget);
    expect(find.text('برو به سبد خرید'), findsOneWidget);
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snack.backgroundColor, Colors.white);
    final tick = tester.widget<Icon>(find.byIcon(Icons.check));
    expect(tick.color, Colors.black);
    expect(
      (tester.getCenter(find.text('به سبد اضافه شد')).dy -
              tester.getCenter(find.text('برو به سبد خرید')).dy)
          .abs(),
      lessThan(8),
    );
    // SnackBar's widget rect includes its margin; measure the content.
    final snackBottom =
        tester.getBottomLeft(find.text('به سبد اضافه شد')).dy;
    expect(snackBottom, lessThan(stickyButtonTop));

    // AppBar actions beside share: cart (badge now shows the added
    // item) and search.
    expect(find.byTooltip('سبد خرید'), findsOneWidget);
    expect(find.byTooltip('جستجو'), findsOneWidget);
    expect(
      find.descendant(
          of: find.byType(Badge), matching: find.text('1')),
      findsOneWidget,
    );

    // The sticky add-to-cart button is replaced by a quantity stepper
    // showing the in-cart count, with remove/add controls. (The
    // in-page cart-box button is below the fold in this viewport, so
    // its stepper is not built yet.)
    expect(find.text('افزودن به سبد خرید'), findsNothing);
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(find.byIcon(Icons.remove), findsOneWidget);
    expect(find.text('عدد در سبد'), findsOneWidget);
    final stepperBox = find
        .ancestor(
          of: find.text('عدد در سبد'),
          matching: find.byType(Container),
        )
        .first;
    expect(tester.getSize(stepperBox).width, lessThan(stickyButtonSize.width));
    expect(find.text('1'), findsNWidgets(2)); // stepper + AppBar badge

    // Plus on the sticky stepper increments the in-cart quantity.
    await tester.tap(find.byIcon(Icons.add).last);
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('2'), findsNWidgets(2)); // stepper + AppBar badge
    expect(find.text('به سبد اضافه شد'), findsNothing);
    expect(
      find.descendant(
          of: find.byType(Badge), matching: find.text('2')),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.remove).last);
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('1'), findsNWidgets(2)); // stepper + AppBar badge
    expect(find.text('به سبد اضافه شد'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('low stock warns above add button; price only in sticky bar',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(DemoAuthService()),
          catalogServiceProvider.overrideWithValue(_LowStockCatalogService()),
          storeServiceProvider.overrideWithValue(DemoStoreService()),
        ],
        child: const MaterialApp(home: ProductDetailPage(id: 5)),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.scrollUntilVisible(
      find.text('فقط ۱ عدد باقی مانده است'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // Scroll a bit more so the warning clears the sticky bottom bar.
    await tester.drag(find.byType(ListView).first, const Offset(0, -200));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('فقط ۱ عدد باقی مانده است'), findsOneWidget);
    // No price block in the cart box anymore.
    expect(find.text('قیمت:'), findsNothing);
    // Price remains only in the sticky bottom bar.
    expect(find.text('تومان 1000'), findsOneWidget);
    // Add-to-cart exists only in the sticky bottom bar.
    expect(find.text('افزودن به سبد خرید'), findsOneWidget);
    // Warning sits above the in-page add-to-cart button.
    final warnBottom =
        tester.getBottomLeft(find.text('فقط ۱ عدد باقی مانده است')).dy;
    final addTop =
        tester.getTopLeft(find.text('افزودن به سبد خرید').first).dy;
    expect(warnBottom, lessThan(addTop));
  });

  testWidgets('scheduled sale displays its countdown', (tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(DemoAuthService()),
          catalogServiceProvider.overrideWithValue(_ScheduledSaleCatalogService()),
          storeServiceProvider.overrideWithValue(DemoStoreService()),
        ],
        child: const MaterialApp(home: ProductDetailPage(id: 5)),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final timer = find.text('ثانیه');
    final gallery = find
        .ancestor(
          of: find.byType(PageView).first,
          matching: find.byType(Container),
        )
        .last;
    expect(timer, findsOneWidget);
    expect(find.text('پایان در'), findsNothing);
    expect(find.text('پیشنهاد شگفت‌انگیز'), findsNothing);
    expect(find.byKey(const ValueKey('sale-banner-title')), findsOneWidget);
    expect(
      tester.getTopLeft(timer).dy,
      lessThan(tester.getTopLeft(gallery).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('heart on product page toggles favorite persisted state',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(DemoAuthService()),
          catalogServiceProvider.overrideWithValue(DemoCatalogService()),
          storeServiceProvider.overrideWithValue(DemoStoreService()),
        ],
        child: const MaterialApp(home: ProductDetailPage(id: 101)),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final container = ProviderScope.containerOf(
        tester.element(find.byIcon(Icons.favorite_border)));
    expect(container.read(favoritesProvider), isNot(contains(101)));

    await tester.tap(find.byIcon(Icons.favorite_border));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(container.read(favoritesProvider), contains(101));

    await tester.tap(find.byIcon(Icons.favorite));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(container.read(favoritesProvider), isNot(contains(101)));
  });

  testWidgets('favorites page lists products and removes on heart tap',
      (tester) async {
    await _pumpFavoritesPage(tester, {101, 102});

    expect(find.text('کرم مرطوب‌کننده آلوئه‌ورا'), findsOneWidget);
    expect(find.text('شامپو بدن لاکچری'), findsOneWidget);

    await tester.tap(find.byTooltip('حذف از علاقه‌مندی‌ها').first);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('کرم مرطوب‌کننده آلوئه‌ورا'), findsNothing);
    expect(find.text('شامپو بدن لاکچری'), findsOneWidget);
  });

  testWidgets('favorites page shows empty state with no favorites',
      (tester) async {
    await _pumpFavoritesPage(tester, const {});

    expect(
        find.text('هنوز محصولی به علاقه‌مندی‌ها اضافه نکرده‌اید'),
        findsOneWidget);
  });

  testWidgets('variable product: pick color+size updates price/stock/cart',
      (tester) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(DemoAuthService()),
          catalogServiceProvider.overrideWithValue(DemoCatalogService()),
          storeServiceProvider.overrideWithValue(DemoStoreService()),
        ],
        child: const MaterialApp(home: ProductDetailPage(id: 999)),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.scrollUntilVisible(
      find.text('رنگ‌بندی و ویژگی‌ها'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('رنگ'), findsOneWidget);
    expect(find.text('حجم'), findsOneWidget);
    expect(find.text('30ml'), findsOneWidget);
    expect(find.text('50ml'), findsOneWidget);
    final blueSwatch = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
          (w.decoration! as BoxDecoration).color == const Color(0xFF1976D2),
    );
    expect(blueSwatch, findsOneWidget);

    // Select blue + 50ml (variation 9002: price 350k, stock 1).
    await tester.scrollUntilVisible(
      blueSwatch,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(blueSwatch);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.scrollUntilVisible(
      find.text('50ml'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('50ml'));
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Sticky bar now shows the selected variation's price.
    expect(find.text('تومان ۳۵۰٬۰۰۰'), findsOneWidget);
    // Low-stock warning for this variation (stock = 1).
    await tester.scrollUntilVisible(
      find.text('فقط ۱ عدد باقی مانده است'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('فقط ۱ عدد باقی مانده است'), findsOneWidget);

    // Adding uses the selected variation id.
    final container = ProviderScope.containerOf(
        tester.element(find.text('افزودن به سبد خرید')));
    await tester.tap(find.text('افزودن به سبد خرید'));
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final items = container.read(cartProvider).items;
    expect(items, hasLength(1));
    expect(items.single.variationId, 9002);
    expect(items.single.quantity, 1);

    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  });
}

class _LowStockCatalogService extends DemoCatalogService {
  @override
  Future<Product?> getProduct(int id) async => const Product(
        id: 5,
        name: 'کالای کم‌موجود',
        price: '1000',
        salePrice: '1000',
        inStock: true,
        stockQuantity: 1,
        stockStatus: 'instock',
      );
}

class _ScheduledSaleCatalogService extends DemoCatalogService {
  @override
  Future<Product?> getProduct(int id) async => Product(
        id: 5,
        name: 'کالای زمان‌دار',
        price: '900',
        regularPrice: '1000',
        salePrice: '900',
        image: 'assets/images/logo.png',
        gallery: ['assets/images/logo.png'],
        onSale: true,
        saleEndsAt: DateTime.now().add(const Duration(minutes: 5)),
      );
}

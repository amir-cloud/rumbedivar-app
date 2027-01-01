import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/core/router_support.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/main.dart';
import 'package:rumbedivar/models/product.dart';
import 'package:rumbedivar/models/store_config.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Regression: the product tabs card (white negarCardDecoration) wraps
// ExpansionTiles, whose header ListTiles asserted "ListTile background
// color or ink splashes may be invisible" because the nearest Material
// was above the colored DecoratedBox.
Future<void> _pumpProduct(WidgetTester tester) async {
  tester.view.devicePixelRatio = 2.0;
  tester.view.physicalSize = const Size(780, 1688);
  addTearDown(tester.view.reset);

  final authState = AuthState(DemoAuthService())
    ..markReady(token: DemoAuthService.demoToken);
  final router = createRouter(authState, initialLocation: '/product/101');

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
      ],
      child: MainApp(router: router),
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
  });

  test('Product.fromJson parses intro/usage aliases', () {
    final p = Product.fromJson(const {
      'id': 9,
      'name': 'محصول تستی',
      'product_intro': 'معرفی تستی',
      'how_to_use': 'روش مصرف تستی',
    });
    expect(p.intro, 'معرفی تستی');
    expect(p.usage, 'روش مصرف تستی');

    final bare = Product.fromJson(const {'id': 10, 'name': 'x'});
    expect(bare.intro, isEmpty);
    expect(bare.usage, isEmpty);
    expect(bare.services, isEmpty);

    final withServices = Product.fromJson(const {
      'id': 11,
      'name': 'y',
      'services': [
        {'title': 'نصب رایگان', 'description': 'در محل'},
        'گارانتی',
        {'title': '   '},
      ],
    });
    expect(withServices.services, hasLength(2));
    expect(withServices.services[0].title, 'نصب رایگان');
    expect(withServices.services[0].description, 'در محل');
    expect(withServices.services[1].title, 'گارانتی');
    expect(withServices.services[1].description, isEmpty);
  });

  test('TermsConfig parses defaults, overrides, and empty items', () {
    final missing = TermsConfig.fromJson(const {});
    expect(missing.enabled, isTrue);
    expect(missing.title, 'شرایط و قوانین');
    expect(missing.items, hasLength(4));

    final off = TermsConfig.fromJson(const {
      'terms': {'enabled': 0, 'title': 'قوانین فروشگاه', 'items': <String>[]},
    });
    expect(off.enabled, isFalse);
    expect(off.title, 'قوانین فروشگاه');
    expect(off.items, isEmpty);
  });

  testWidgets('product tabs build without ListTile ink-splash assertion',
      (tester) async {
    await _pumpProduct(tester);

    // Breadcrumb sits immediately above the product image.
    expect(find.byIcon(Icons.home_outlined), findsWidgets);
    expect(find.text('خانه'), findsWidgets);
    expect(find.text('مراقبت شخصی'), findsWidgets);
    expect(find.byIcon(Icons.chevron_right), findsWidgets);
    final breadcrumb = find.byKey(const ValueKey('product-breadcrumb'));
    final breadcrumbBottom = tester.getBottomLeft(breadcrumb).dy;
    final productImageTop = tester.getTopLeft(find.byType(PageView)).dy;
    expect(breadcrumbBottom, lessThan(productImageTop));
    final homeIcon = find.descendant(
      of: breadcrumb,
      matching: find.byIcon(Icons.home_outlined),
    );
    expect(
      tester.getTopRight(homeIcon).dx,
      greaterThan(tester.getRect(breadcrumb).right - 10),
    );
    // (Technical specs + seller info are asserted below after
    // scrolling to them — the intro box pushes them out of the
    // initially built cache region.)
    // (Payment methods section is asserted below after scrolling to it.)
    // Rating meta lives inside the title box (no separate box below):
    // star + rating, review count, and Q&A label.
    expect(find.textContaining('امتیاز 132 کاربر'), findsOneWidget);
    expect(find.text('132 دیدگاه'), findsOneWidget);
    expect(find.text('پرسش و پاسخ'), findsOneWidget);
    // Product title remains bold.
    final title = tester.widget<Text>(find.byWidgetPredicate(
      (w) =>
          w is Text &&
          w.data == 'کرم مرطوب‌کننده آلوئه‌ورا' &&
          w.style?.fontSize == 19,
    ));
    expect(title.style?.fontWeight, FontWeight.bold);

    // Product introduction section below the title box, with usage.
    await tester.scrollUntilVisible(
      find.text('معرفی کالا'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('معرفی کالا'), findsOneWidget);
    expect(find.textContaining('رطوبت پوست را حفظ'), findsOneWidget);
    expect(find.text('روش استفاده'), findsOneWidget);
    expect(find.textContaining('روی پوست تمیز صورت'), findsOneWidget);

    // Below the intro box: technical specs, then seller info.
    await tester.scrollUntilVisible(
      find.text('مشخصات کالا'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('مشخصات کالا'), findsOneWidget);
    expect(find.text('ALOE-101'), findsOneWidget);
    expect(find.text('اطلاعات فروشنده'), findsOneWidget);
    expect(find.text('فروشگاه نمونه'), findsOneWidget);
    expect(find.text('+50 فروش موفق'), findsOneWidget);

    // Payment methods section below seller info, with descriptions.
    await tester.scrollUntilVisible(
      find.text('روش پرداخت'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('روش پرداخت'), findsOneWidget);
    expect(find.text('پرداخت در محل (نمایشی)'), findsOneWidget);
    expect(find.textContaining('هنگام تحویل کالا به پیک'), findsOneWidget);
    expect(find.text('کارت به کارت (نمایشی)'), findsOneWidget);
    expect(find.textContaining('کارت به کارت واریز'), findsOneWidget);
    // Product services section (above payment methods).
    expect(find.text('خدمات کالا'), findsOneWidget);
    expect(find.text('نصب و راه‌اندازی رایگان'), findsOneWidget);
    expect(find.textContaining('تکنسین در محل'), findsOneWidget);
    expect(find.text('گارانتی ۱۸ ماهه'), findsOneWidget);
    // Terms & conditions section below payment methods.
    await tester.scrollUntilVisible(
      find.text('شرایط و قوانین'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('شرایط و قوانین'), findsOneWidget);
    expect(find.textContaining('بازگشت کالا تا ۷ روز'), findsOneWidget);
    expect(find.textContaining('پشتیبانی پاسخ‌گو'), findsOneWidget);
    // Back to the top so the title-box meta taps below still work.
    await tester.drag(find.byType(ListView).first, const Offset(0, 1600));
    await tester.pump(const Duration(milliseconds: 300));

    // Tapping «دیدگاه‌ها» in the title box scrolls to the reviews
    // section and expands it.
    await tester.tap(find.text('132 دیدگاه'));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('نظرات کاربران'), findsOneWidget);
    expect(tester.getTopLeft(find.text('نظرات کاربران')).dy, lessThan(300));
    expect(
      tester
          .getTopLeft(find.textContaining('بافت سبک'))
          .dy,
      lessThan(844),
    );
    // The in-page submit form is gone; a view-all button replaces it.
    expect(find.text('نظر خود را بنویسید...'), findsNothing);
    expect(find.text('مشاهده همه دیدگاه‌ها'), findsOneWidget);

    // Scroll the lazy ListView until the tabs card is built.
    for (var i = 0; i < 6 && find.text('توضیحات محصول').evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -800));
      await tester.pump(const Duration(milliseconds: 300));
    }

    expect(find.text('توضیحات محصول'), findsOneWidget);
    for (final tile in tester.widgetList<ExpansionTile>(
      find.byType(ExpansionTile),
    )) {
      expect(tile.shape, const Border());
      expect(tile.collapsedShape, const Border());
    }
    // Flush related-product demo delays so no timers leak at teardown.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping Q&A meta scrolls to and expands the Q&A section',
      (tester) async {
    await _pumpProduct(tester);

    await tester.tap(find.text('پرسش و پاسخ'));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final headerTop = tester.getTopLeft(find.text('پرسش و پاسخ').last).dy;
    expect(headerTop, lessThan(600));
    final bodyTop = tester
        .getTopLeft(find.textContaining('پرسش خود را درباره این کالا'))
        .dy;
    expect(bodyTop, greaterThan(headerTop));
    expect(bodyTop, lessThan(844));
    expect(tester.takeException(), isNull);
  });
}

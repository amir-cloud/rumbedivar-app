import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/models/order.dart';
import 'package:rumbedivar/screens/product_detail_page.dart';
import 'package:rumbedivar/theme/negarshop_theme.dart';
import 'package:rumbedivar/widgets/button_styles/styled_button.dart';
import 'package:rumbedivar/widgets/home_product_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    // Cart persists to secure storage; without a handler the write
    // (and therefore _addToCart) never completes in tests.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (call) async => null,
    );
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

    // Add-to-cart buttons (in-page cart box + sticky bottom bar).
    expect(find.text('افزودن به سبد خرید'), findsWidgets);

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

    // Tapping the sticky add button shows the green success toast
    // above the buy buttons, with a go-to-cart action.
    await tester.tap(find.byType(StyledButton).last);
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('به سبد اضافه شد'), findsOneWidget);
    expect(find.text('برو به سبد خرید'), findsOneWidget);
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snack.backgroundColor, NegarColors.inStock);
    final tick = tester.widget<Icon>(find.byIcon(Icons.check));
    expect(tick.color, NegarColors.inStock);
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
    expect(find.text('1'), findsNWidgets(2)); // stepper + AppBar badge

    // Plus on the sticky stepper increments the in-cart quantity.
    await tester.tap(find.byIcon(Icons.add).last);
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('2'), findsNWidgets(2)); // stepper + AppBar badge
    expect(
      find.descendant(
          of: find.byType(Badge), matching: find.text('2')),
      findsOneWidget,
    );

    // Let the toast timer expire so nothing leaks at teardown.
    await tester.pump(const Duration(seconds: 4));
  });
}

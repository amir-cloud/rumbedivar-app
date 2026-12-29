import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/core/router_support.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/main.dart';
import 'package:rumbedivar/models/notification.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/widgets/notifications_bell.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Home bell: badge shows unread count, tapping opens the notifications
// page which lists the notifications.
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

  test('AppNotification.fromJson parses plugin + fallback shapes', () {
    final n = AppNotification.fromJson(const {
      'id': 7,
      'title': 'سفارش',
      'message': 'ارسال شد',
      'is_read': true,
      'date_created': '۱۴۰۳/۰۸/۰۱',
      'url': '/orders/7',
      'type': 'order',
    });
    expect(n.id, 7);
    expect(n.title, 'سفارش');
    expect(n.body, 'ارسال شد');
    expect(n.isRead, isTrue);
    expect(n.date, '۱۴۰۳/۰۸/۰۱');
    expect(n.link, '/orders/7');
    expect(n.hasLink, isTrue);

    final bare = AppNotification.fromJson(const {'id': '3'});
    expect(bare.id, 3);
    expect(bare.isRead, isFalse);
    expect(bare.hasLink, isFalse);
  });

  testWidgets('home shows bell with unread badge and opens notifications', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);

    final notifications = DemoNotificationsService();
    final authState = AuthState(DemoAuthService())
      ..markReady(token: DemoAuthService.demoToken);
    final router = createRouter(authState, initialLocation: '/home');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(DemoAuthService()),
          catalogServiceProvider.overrideWithValue(DemoCatalogService()),
          checkoutServiceProvider.overrideWithValue(DemoCheckoutService()),
          ordersServiceProvider.overrideWithValue(DemoOrdersService()),
          customerServiceProvider.overrideWithValue(DemoCustomerService()),
          storeServiceProvider.overrideWithValue(DemoStoreService()),
          notificationsServiceProvider.overrideWithValue(notifications),
        ],
        child: MainApp(router: router),
      ),
    );
    // Boot + notifications resolve.
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Bell next to the search box, with the 2 unread demo notifications.
    expect(find.byIcon(Icons.notifications), findsOneWidget);
    expect(find.byTooltip('پیام‌ها'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    // Ringed by a circular border in the search box's color. (Scoped to
    // the bell: the loyalty club button shares the same ring style.)
    final theme = Theme.of(tester.element(find.byTooltip('پیام‌ها')));
    expect(
      find.descendant(
        of: find.byType(NotificationsBell),
        matching: find.byWidgetPredicate((w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).shape == BoxShape.circle &&
            (w.decoration as BoxDecoration).border != null &&
            ((w.decoration as BoxDecoration).border as Border)
                    .top
                    .color ==
                theme.colorScheme.outlineVariant),
      ),
      findsOneWidget,
    );

    // Sticky header: search + bell stay pinned after scrolling down.
    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(0, -600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('پیام‌ها'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    await tester.tap(find.byTooltip('پیام‌ها'));
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('پیام‌ها'), findsWidgets);
    // «خواندن همه» action opposite the title, while unread remain.
    expect(find.byIcon(Icons.done_all), findsOneWidget);
    expect(find.text('خواندن همه'), findsOneWidget);
    // Label first (rightmost in RTL), icon after it.
    expect(
      tester.getCenter(find.text('خواندن همه')).dx,
      greaterThan(tester.getCenter(find.byIcon(Icons.done_all)).dx),
    );
    expect(find.byIcon(Icons.notifications), findsNWidgets(2));

    await tester.tap(find.text('خواندن همه'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // All read: the action disappears and every row shows read.
    expect(find.text('خواندن همه'), findsNothing);
    expect(find.byIcon(Icons.notifications_none_outlined), findsNWidgets(3));
    // Linked rows use the RTL forward chevron (flips to point left in
    // RTL), never chevron_left (which would flip to point right).
    expect(find.byIcon(Icons.chevron_right), findsNWidgets(2));
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    expect(find.text('تخفیف ویژه اپلیکیشن'), findsOneWidget);
    expect(find.text('سفارش 9002 در حال پردازش است'), findsOneWidget);
    expect(find.text('خوش آمدید'), findsOneWidget);
  });

  testWidgets('notifications page shows empty state when list is empty',
      (tester) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);

    final authState = AuthState(DemoAuthService())
      ..markReady(token: DemoAuthService.demoToken);
    final router =
        createRouter(authState, initialLocation: '/notifications');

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
              .overrideWithValue(DemoNotificationsService(const [])),
        ],
        child: MainApp(router: router),
      ),
    );
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byIcon(Icons.notifications_none_outlined), findsWidgets);
    expect(find.text('هنوز پیامی نیومده'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('هنوز پیامی نیومده')).style?.fontWeight,
      FontWeight.w700,
    );
    expect(
      find.text(
          'جدیدترین پیشنهاد ها ، تخفیف ها و وضعیت سفارشات را اینجا نمایش می دهیم.'),
      findsOneWidget,
    );
    expect(find.text('مشاهده فروشگاه'), findsOneWidget);
    // No read-all action when nothing is unread.
    expect(find.text('خواندن همه'), findsNothing);

    await tester.tap(find.text('مشاهده فروشگاه'));
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('دسته بندی ها'), findsWidgets);
  });
}

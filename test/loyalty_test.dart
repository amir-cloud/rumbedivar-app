import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/core/api_client.dart';
import 'package:rumbedivar/core/router_support.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/main.dart';
import 'package:rumbedivar/models/loyalty.dart';
import 'package:rumbedivar/models/store_config.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/services/loyalty_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Customer club: Home loyalty icon opens the club page with balance,
// missions (claim), rewards (redeem), my discount codes (copy) and
// points history.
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

  test('LoyaltySummary.fromJson parses the plugin shape', () {
    final s = LoyaltySummary.fromJson(const {
      'success': true,
      'loyalty': {
        'balance': 340,
        'lifetime_points': 1020,
        'missions': [
          {
            'id': 'first-order',
            'title': 'اولین خرید',
            'points': 100,
            'target': 1,
            'progress': 1,
            'status': 'claimable',
            'link': '/catalog',
          },
          {
            'id': 'welcome',
            'title': 'خوش‌آمدگویی',
            'points': 50,
            'target': 1,
            'progress': 1,
          },
        ],
        'rewards': [
          {
            'id': 'off-10',
            'title': '۱۰٪ تخفیف',
            'points_cost': 400,
            'discount_type': 'percent',
            'amount': 10,
          },
        ],
        'codes': [
          {
            'id': 9,
            'code': 'RBD-OFF10-2-ABC123',
            'status': 'active',
            'amount': 10,
            'discount_type': 'percent',
            'expires_at': '2999-01-01T00:00:00+03:30',
          },
          {'id': 8, 'code': 'OLD1', 'status': 'used'},
        ],
        'history': [
          {
            'id': 3,
            'type': 'redeem',
            'title': '۱۰٪ تخفیف',
            'points': -400,
            'balance_after': 70,
            'date_created': '2026-12-28T10:00:00+03:30',
          },
        ],
      },
    });
    expect(s.balance, 340);
    expect(s.lifetimePoints, 1020);
    expect(s.missions, hasLength(2));
    expect(s.missions[0].isClaimable, isTrue);
    // No status field: progress >= target derives to claimable.
    expect(s.missions[1].isClaimable, isTrue);
    expect(s.missions[0].fraction, 1.0);
    expect(s.rewards.single.canAfford(s.balance), isFalse);
    expect(s.rewards.single.missingPoints(s.balance), 60);
    expect(s.codes[0].isActive, isTrue);
    expect(s.codes[1].status, LoyaltyCodeStatus.used);
    expect(s.history.single.isEarn, isFalse);
    expect(s.history.single.balanceAfter, 70);

    // Past ISO expiry demotes an active code to expired.
    final expired = LoyaltyCode.fromJson(const {
      'id': 1,
      'code': 'X1',
      'status': 'active',
      'expires_at': '2000-01-01T00:00:00+00:00',
    });
    expect(expired.status, LoyaltyCodeStatus.expired);

    // Bare fallback values.
    final bare = LoyaltySummary.fromJson(const {'balance': '25'});
    expect(bare.balance, 25);
    expect(bare.missions, isEmpty);
  });

  test('LoyaltyConfig parses the /config loyalty block', () {
    final off = AppConfig.fromJson(const {
      'success': true,
      'config': {
        'loyalty': {'enabled': 0, 'show_home_icon': 0},
      },
    });
    expect(off.loyalty.enabled, isFalse);
    expect(off.loyalty.showHomeIcon, isFalse);
    expect(off.loyalty.displayTitle, 'باشگاه مشتریان');

    // Missing block (older servers) defaults to enabled.
    final missing = AppConfig.fromJson(const {'success': true, 'config': {}});
    expect(missing.loyalty.enabled, isTrue);
    expect(missing.loyalty.showHomeIcon, isTrue);
  });

  testWidgets('home loyalty icon opens club page; claim and redeem work', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);

    await _pumpApp(tester, '/home');

    // Loyalty button next to the search box (ringed like the bell).
    expect(find.byTooltip('باشگاه مشتریان'), findsOneWidget);
    expect(find.byIcon(Icons.emoji_events_outlined), findsOneWidget);

    await tester.tap(find.byTooltip('باشگاه مشتریان'));
    await _pumpFrames(tester);

    expect(find.text('باشگاه مشتریان'), findsWidgets);
    expect(find.text('موجودی امتیاز شما'), findsOneWidget);
    // Demo balance 340, formatted with Persian digits.
    expect(find.text('۳۴۰ امتیاز'), findsOneWidget);
    expect(find.text('کسب امتیاز'), findsOneWidget);
    expect(
      find.text('ماموریت‌ها را کامل کنید و امتیاز بگیرید'),
      findsOneWidget,
    );
    expect(find.text('تکمیل پروفایل'), findsOneWidget);
    expect(find.text('خوش‌آمدگویی به باشگاه'), findsOneWidget);
    // Already-claimed welcome mission.
    expect(find.text('دریافت شده'), findsOneWidget);

    // Claim the profile mission (+30): 340 -> 370, button becomes received.
    await tester.tap(find.text('دریافت امتیاز').first);
    await _pumpFrames(tester);
    expect(find.text('امتیاز ماموریت دریافت شد'), findsOneWidget);
    expect(find.text('۳۷۰ امتیاز'), findsOneWidget);
    expect(find.text('دریافت شده'), findsNWidgets(2));

    // In-progress mission further down keeps its progress text.
    await _scrollDownUntil(tester, find.text('۱ از ۳'));
    await _pumpFrames(tester);
    expect(find.text('۱ از ۳'), findsOneWidget);

    // Rewards section: the affordable fixed discount (250 <= 370).
    await _scrollDownUntil(tester, find.text('۵۰ هزار تومان تخفیف خرید بعدی'));
    await _pumpFrames(tester);
    expect(find.text('۵۰ هزار تومان تخفیف خرید بعدی'), findsOneWidget);

    // Redeem the affordable reward behind its confirm dialog.
    final fixedCard = find.widgetWithText(
      Card,
      '۵۰ هزار تومان تخفیف خرید بعدی',
    );
    await tester.ensureVisible(fixedCard);
    await _pumpFrames(tester, 3);
    await tester.tap(
      find.descendant(of: fixedCard, matching: find.text('دریافت جایزه')),
    );
    await _pumpFrames(tester);
    expect(find.text('دریافت جایزه'), findsWidgets);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'دریافت جایزه'),
      ),
    );
    await _pumpFrames(tester, 20);

    // 370 - 250 = 120; snackbar announces the prize.
    expect(
      find.text('جایزه دریافت شد! کد تخفیف در بخش «کدهای تخفیف من» اضافه شد'),
      findsOneWidget,
    );

    // The expensive reward (800) stays unaffordable after redeeming.
    await _scrollDownUntil(tester, find.text('ارسال رایگان یک سفارش'));
    await _pumpFrames(tester);
    final freeShipCard = find.widgetWithText(Card, 'ارسال رایگان یک سفارش');
    final freeShipButton = find.descendant(
      of: freeShipCard,
      matching: find.byType(FilledButton),
    );
    expect(tester.widget<FilledButton>(freeShipButton).onPressed, isNull);
    expect(find.textContaining('امتیاز دیگر نیاز دارید'), findsWidgets);

    // My codes: the minted demo code appears and copies to clipboard.
    await _scrollDownUntil(tester, find.text('کدهای تخفیف من'));
    await _pumpFrames(tester);
    expect(find.textContaining('RBD-OFF-FIXED-50K-DEMO'), findsOneWidget);
    expect(find.text('فعال'), findsWidgets);

    await tester.ensureVisible(find.byIcon(Icons.content_copy_outlined).first);
    await _pumpFrames(tester, 3);
    await tester.tap(find.byIcon(Icons.content_copy_outlined).first);
    // SnackBars queue: the redeem one must expire before this shows,
    // and this one expires 4s later — poll instead of fixed pumps.
    for (
      var i = 0;
      i < 80 && find.text('کد تخفیف کپی شد').evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('کد تخفیف کپی شد'), findsOneWidget);

    // Points history at the bottom.
    await _scrollDownUntil(tester, find.text('تاریخچه امتیازات'));
    await _pumpFrames(tester);
    expect(find.text('امتیاز خرید سفارش ۹۰۰۱'), findsOneWidget);
    expect(find.text('+۲۴۰'), findsOneWidget);
    // The redeem just made is the newest history row.
    expect(find.text('−۲۵۰'), findsOneWidget);
  });

  testWidgets('loyalty page shows retry state when the server errors', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);

    await _pumpApp(tester, '/loyalty', failing: true);

    expect(find.text('باشگاه مشتریان فعلاً در دسترس نیست'), findsOneWidget);
    expect(find.text('تلاش مجدد'), findsOneWidget);
  });
}

Future<void> _pumpApp(
  WidgetTester tester,
  String route, {
  bool failing = false,
}) async {
  final authState = AuthState(DemoAuthService())
    ..markReady(token: DemoAuthService.demoToken);
  final router = createRouter(authState, initialLocation: route);
  final loyalty = failing ? _FailingLoyaltyService() : DemoLoyaltyService();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(DemoAuthService()),
        catalogServiceProvider.overrideWithValue(DemoCatalogService()),
        checkoutServiceProvider.overrideWithValue(DemoCheckoutService()),
        ordersServiceProvider.overrideWithValue(DemoOrdersService()),
        customerServiceProvider.overrideWithValue(DemoCustomerService()),
        storeServiceProvider.overrideWithValue(DemoStoreService()),
        notificationsServiceProvider.overrideWithValue(
          DemoNotificationsService(),
        ),
        loyaltyServiceProvider.overrideWithValue(loyalty),
        blogServiceProvider.overrideWithValue(DemoBlogService()),
      ],
      child: MainApp(router: router),
    ),
  );
  await _pumpFrames(tester);
}

/// Drags the loyalty page list down until [finder] is built.
Future<void> _scrollDownUntil(WidgetTester tester, Finder finder) async {
  final scrollable = find.byType(Scrollable).last;
  for (var i = 0; i < 15 && finder.evaluate().isEmpty; i++) {
    await tester.drag(scrollable, const Offset(0, -400));
    await _pumpFrames(tester, 3);
  }
}

Future<void> _pumpFrames(WidgetTester tester, [int times = 15]) async {
  for (var i = 0; i < times; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _FailingLoyaltyService extends LoyaltyService {
  // ApiClient is never used: getLoyalty throws before any socket.
  _FailingLoyaltyService() : super(ApiClient());
  @override
  Future<LoyaltySummary> getLoyalty() async => throw StateError('boom');
}

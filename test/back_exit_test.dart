// System-back policy on the main shell (ExitConfirmScope):
// - Home: first back press shows the exit hint, second press within the
//   window exits via SystemNavigator.pop.
// - Other tabs: back returns Home instead of exiting.
// - Pushed sub-pages: back pops normally.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rumbedivar/core/router_support.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/main.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/screens/home_page.dart';
import 'package:rumbedivar/widgets/exit_confirm_scope.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var platformPops = 0;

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

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    platformPops = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method.contains('pop')) platformPops++;
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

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
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return router;
  }

  Future<void> pressBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('home: first back shows hint, second back exits', (tester) async {
    await pumpAt(tester, '/home');
    expect(find.byType(HomePage), findsOneWidget);

    await pressBack(tester);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text(ExitConfirmScope.exitHint), findsOneWidget);
    expect(platformPops, 0);

    await pressBack(tester);
    expect(platformPops, 1);
  });

  testWidgets('other tab: back returns home instead of exiting', (tester) async {
    await pumpAt(tester, '/catalog');

    await pressBack(tester);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text(ExitConfirmScope.exitHint), findsNothing);
    expect(platformPops, 0);
  });

  testWidgets('pushed sub-page: back pops to home', (tester) async {
    final router = await pumpAt(tester, '/home');
    router.push('/profile/info');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await pressBack(tester);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text(ExitConfirmScope.exitHint), findsNothing);
    expect(platformPops, 0);
  });
}

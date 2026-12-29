// Neither the shell AppBar nor the sticky search header changes color
// on scroll: AppBar scrolledUnderElevation is 0 (theme) and the sticky
// header keeps a constant scaffold background.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/core/router_support.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/main.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  testWidgets('bars keep constant color on scroll (no scrolled-under tint)',
      (tester) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);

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

    final headerFinder = find.byKey(const ValueKey('homeStickyHeader'));
    expect(headerFinder, findsOneWidget);

    Color headerColor() {
      final widget = tester.widget<Container>(headerFinder);
      return (widget.decoration! as BoxDecoration).color!;
    }

    final theme = Theme.of(tester.element(headerFinder));
    expect(theme.appBarTheme.scrolledUnderElevation, 0);
    expect(headerColor(), theme.scaffoldBackgroundColor);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -800),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Unchanged after scrolling (no tint transition on either bar).
    expect(headerColor(), theme.scaffoldBackgroundColor);
  });
}

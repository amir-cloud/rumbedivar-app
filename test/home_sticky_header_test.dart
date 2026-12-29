// Sticky search header tint follows the scroll position so it transitions
// together with the shell AppBar's scrolled-under color:
// scaffold background at rest -> surfaceContainer once scrolled.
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

  testWidgets('sticky header color eases to scrolled-under surface on scroll',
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
    expect(headerColor(), theme.scaffoldBackgroundColor);
    expect(headerColor(), isNot(theme.colorScheme.surfaceContainer));

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -800),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(headerColor(), theme.colorScheme.surfaceContainer);
  });
}

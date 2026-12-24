import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/core/router_support.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/main.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Regression: demo landing carries no featured products, so the Home
// «تخفیفات ویژه» rail must fall back to catalog on-sale products.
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

  testWidgets('home offers rail falls back to discounted catalog products',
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
        ],
        child: MainApp(router: router),
      ),
    );
    // Boot (~300ms) + sale products (~350ms) resolve.
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('تخفیفات ویژه'), findsOneWidget);
    // Discounted demo products appear in the rail…
    expect(find.text('کرم مرطوب‌کننده آلوئه‌ورا'), findsWidgets);
    expect(find.text('رژ لب مات مخملی'), findsWidgets);
    // …and the empty message is gone.
    expect(find.text('محصولی برای نمایش نیست'), findsNothing);
  });
}

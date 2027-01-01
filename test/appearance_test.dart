// Server-driven appearance (GET /config → config.appearance):
// model parsing, enum fallbacks, and prod-mode widgets honoring
// non-default server styles. Run WITHOUT --dart-define=DEMO_MODE=true so
// kDemoMode is false and the production branches are exercised.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/core/router_support.dart';
import 'package:rumbedivar/demo/demo_data.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/main.dart';
import 'package:rumbedivar/models/landing.dart';
import 'package:rumbedivar/models/store_config.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/theme/negarshop_theme.dart';
import 'package:rumbedivar/widgets/button_styles/button_style.dart';
import 'package:rumbedivar/widgets/home_styles/home_style.dart';
import 'package:rumbedivar/widgets/home_styles/home_style_homes.dart';
import 'package:rumbedivar/widgets/input_styles/input_style.dart';
import 'package:rumbedivar/widgets/product_cards/card_style.dart';
import 'package:rumbedivar/widgets/product_cards/product_style_cards.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Store service whose boot config carries non-default server styles.
class _StyledStoreService extends DemoStoreService {
  @override
  Future<({AppConfig config, LandingData landing, StoreInfo store})> loadBoot({
    bool force = false,
  }) async {
    await Future.delayed(const Duration(milliseconds: 50));
    return (
      config: const AppConfig(
        appearance: AppearanceConfig(
          homeStyle: 'minimal',
          productCardStyle: 'dark',
          inputStyle: 'pill',
          buttonStyle: 'neon',
          homeBackgroundColor: '#123456',
          pageBackgroundColor: '#654321',
        ),
      ),
      landing: demoLanding,
      store: demoStore,
    );
  }
}

Future<void> _pumpFrames(WidgetTester tester, {int frames = 18}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpApp(WidgetTester tester, {required String location}) async {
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
        storeServiceProvider.overrideWithValue(_StyledStoreService()),
      ],
      child: MainApp(router: router),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    // Real font metrics: the Ahem test font overflows the shell app bar.
    try {
      final loader = FontLoader('IRANSans')
        ..addFont(rootBundle.load('assets/fonts/IRANSans-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/IRANSans-Medium.ttf'))
        ..addFont(rootBundle.load('assets/fonts/IRANSans-Bold.ttf'));
      await loader.load();
    } catch (_) {}
  });

  group('AppearanceConfig.fromJson', () {
    test('parses snake_case appearance block', () {
      final a = AppearanceConfig.fromJson({
        'appearance': {
          'home_style': 'dark',
          'product_card_style': 'minimal',
          'input_style': 'pill',
          'button_style': 'neon',
        },
      });
      expect(a.homeStyle, 'dark');
      expect(a.productCardStyle, 'minimal');
      expect(a.inputStyle, 'pill');
      expect(a.buttonStyle, 'neon');
    });

    test('camelCase and top-level keys accepted', () {
      final a = AppearanceConfig.fromJson({
        'appearance': {'homeStyle': 'glass'},
        'input_style': 'accent',
      });
      expect(a.homeStyle, 'glass');
      expect(a.inputStyle, 'accent');
      expect(a.productCardStyle, 'ecommerce'); // default
      expect(a.buttonStyle, 'current'); // default
    });

    test('missing appearance falls back to defaults', () {
      final a = AppearanceConfig.fromJson({});
      expect(a.homeStyle, 'current');
      expect(a.productCardStyle, 'ecommerce');
      expect(a.inputStyle, 'current');
      expect(a.buttonStyle, 'current');
    });

    test('AppConfig carries appearance', () {
      final c = AppConfig.fromJson({
        'enable_registration': true,
        'appearance': {'button_style': 'pill'},
      });
      expect(c.appearance.buttonStyle, 'pill');
    });

    test('parses colors from the WordPress config response envelope', () {
      final config = AppConfig.fromJson({
        'success': true,
        'config': {
          'appearance': {
            'home_background_color': '#123456',
            'page_background_color': '#ABCDEF',
          },
        },
      });

      expect(config.appearance.homeBackgroundColor, '#123456');
      expect(config.appearance.pageBackgroundColor, '#ABCDEF');
      expect(parseHexColor(config.appearance.homeBackgroundColor),
          const Color(0xFF123456));
      expect(parseHexColor(config.appearance.pageBackgroundColor),
          const Color(0xFFABCDEF));
    });

    test('invalid background color falls back instead of throwing', () {
      expect(parseHexColor('not-a-color'), isNull);
      expect(parseHexColor('#ABC'), const Color(0xFFAABBCC));
    });
  });

  group('enum fromName fallbacks', () {
    test('known names resolve', () {
      expect(HomeStyleX.fromName('editorial'), HomeStyle.editorial);
      expect(ProductCardStyleX.fromName('dark'), ProductCardStyle.dark);
      expect(InputStyleX.fromName('pill'), InputStyle.pill);
      expect(AppButtonStyleX.fromName('neon'), AppButtonStyle.neon);
    });

    test('unknown/null fall back to defaults', () {
      expect(HomeStyleX.fromName('bogus'), HomeStyle.current);
      expect(HomeStyleX.fromName(null), HomeStyle.current);
      expect(ProductCardStyleX.fromName('bogus'), ProductCardStyle.ecommerce);
      expect(InputStyleX.fromName(''), InputStyle.current);
      expect(AppButtonStyleX.fromName('nope'), AppButtonStyle.current);
    });
  });

  testWidgets('prod home honors server home_style', (tester) async {
    await _pumpApp(tester, location: '/home');
    await _pumpFrames(tester);
    expect(find.byType(HomeStyleBody), findsOneWidget);
    final header = tester.widget<Container>(
        find.byKey(const ValueKey('homeStickyHeader')));
    expect((header.decoration! as BoxDecoration).color, const Color(0xFF123456));
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp))
          .theme!
          .scaffoldBackgroundColor,
      const Color(0xFF654321),
    );
  });

  testWidgets('prod inside page uses server page background', (tester) async {
    await _pumpApp(tester, location: '/product/101');
    await _pumpFrames(tester);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Scaffold &&
            widget.backgroundColor == const Color(0xFF654321),
      ),
      findsWidgets,
    );
  });

  testWidgets('prod search honors server product_card_style', (tester) async {
    await _pumpApp(tester, location: '/search');
    await _pumpFrames(tester, frames: 5);
    final query = demoProducts.first.name.split(' ').first;
    await tester.enterText(find.byType(TextField).first, query);
    await _pumpFrames(tester, frames: 15);
    expect(find.byType(ProductStyleCard), findsWidgets);
  });

  testWidgets('prod login honors server input_style', (tester) async {
    await _pumpApp(tester, location: '/login');
    await _pumpFrames(tester);
    final field = tester.widget<TextField>(
      find.descendant(
        of: find.byType(TextFormField).first,
        matching: find.byType(TextField),
      ),
    );
    final border = field.decoration?.enabledBorder;
    expect(border, isA<OutlineInputBorder>());
    expect(
      (border! as OutlineInputBorder).borderRadius,
      BorderRadius.circular(30),
    ); // pill style
  });
}

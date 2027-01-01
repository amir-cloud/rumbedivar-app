// Bundled demo config (assets/config.json): same parser/shape as the
// server GET /config response, and every style name in the file must
// resolve to a real enum value (no silent fallback to defaults).
//
// Selector-disable widget tests need DEMO_MODE (switchers render nothing
// in prod): flutter test test/bundled_config_test.dart --dart-define=DEMO_MODE=true
// Without it they are skipped.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/config/bundled_config.dart';
import 'package:rumbedivar/config/demo_config.dart';
import 'package:rumbedivar/demo/demo_data.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/models/landing.dart';
import 'package:rumbedivar/models/store_config.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/widgets/button_styles/button_style.dart';
import 'package:rumbedivar/widgets/home_styles/home_style.dart';
import 'package:rumbedivar/widgets/input_styles/input_style.dart';
import 'package:rumbedivar/widgets/input_styles/input_style_switcher.dart';
import 'package:rumbedivar/widgets/product_cards/card_style.dart';

/// Store service whose boot config carries the given appearance
/// (mirrors appearance_test's _StyledStoreService).
class _ConfigStoreService extends DemoStoreService {
  _ConfigStoreService(this._appearance);
  final AppearanceConfig _appearance;

  @override
  Future<({AppConfig config, LandingData landing, StoreInfo store})> loadBoot(
      {bool force = false}) async {
    await Future.delayed(const Duration(milliseconds: 50));
    return (
      config: AppConfig(appearance: _appearance),
      landing: demoLanding,
      store: demoStore,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Plain test() (real async): loadBoot awaits a real asset load, then
  // _demoDelay's Future.delayed timer — both deadlock under the
  // testWidgets fake-async clock.
  test('bundled config.json parses with valid style names', () async {
    final config = await loadBundledConfig();
    final a = config.appearance;
    expect(HomeStyleX.fromName(a.homeStyle).name, a.homeStyle);
    expect(ProductCardStyleX.fromName(a.productCardStyle).name,
        a.productCardStyle);
    expect(InputStyleX.fromName(a.inputStyle).name, a.inputStyle);
    expect(AppButtonStyleX.fromName(a.buttonStyle).name, a.buttonStyle);
    expect(a.homeBackgroundColor, '#FFFBFE');
    expect(a.pageBackgroundColor, '#F6F7F9');
  });

  test('demo boot config comes from bundled config.json', () async {
    final boot = await DemoStoreService().loadBoot();
    final bundled = await loadBundledConfig();
    expect(boot.config.appearance.homeStyle, bundled.appearance.homeStyle);
    expect(boot.config.appearance.productCardStyle,
        bundled.appearance.productCardStyle);
    expect(boot.config.appearance.inputStyle, bundled.appearance.inputStyle);
    expect(boot.config.appearance.buttonStyle, bundled.appearance.buttonStyle);
    expect(boot.config.enableRegistration, bundled.enableRegistration);
    expect(boot.config.orderNotesEnabled, bundled.orderNotesEnabled);
  });

  group('selector toggles (appearance.selectors)', () {
    // The shipped bundled config deliberately disables every demo style
    // selector (labs stay hidden in demo captures). Parser *defaults*
    // (missing keys -> enabled) are covered by the tests below.
    test('bundled config.json disables all selectors as shipped', () async {
      final a = (await loadBundledConfig()).appearance;
      expect(a.homeSelectorEnabled, isFalse);
      expect(a.productCardSelectorEnabled, isFalse);
      expect(a.inputSelectorEnabled, isFalse);
      expect(a.buttonSelectorEnabled, isFalse);
      expect(a.anySelectorEnabled, isFalse);
    });

    test('nested snake_case selectors parse, missing keys default true', () {
      final a = AppearanceConfig.fromJson({
        'appearance': {
          'selectors': {'home_style': false, 'input_style': false},
        },
      });
      expect(a.homeSelectorEnabled, isFalse);
      expect(a.inputSelectorEnabled, isFalse);
      expect(a.productCardSelectorEnabled, isTrue);
      expect(a.buttonSelectorEnabled, isTrue);
      expect(a.anySelectorEnabled, isTrue);
    });

    test('camelCase and top-level selectors parse', () {
      final a = AppearanceConfig.fromJson({
        'selectors': {'buttonStyle': false, 'productCardStyle': 'false'},
      });
      expect(a.buttonSelectorEnabled, isFalse);
      expect(a.productCardSelectorEnabled, isFalse);
      expect(a.homeSelectorEnabled, isTrue);
      expect(a.inputSelectorEnabled, isTrue);
    });

    test('all false -> anySelectorEnabled is false', () {
      final a = AppearanceConfig.fromJson({
        'appearance': {
          'selectors': {
            'home_style': false,
            'product_card_style': 0,
            'input_style': 'no',
            'button_style': false,
          },
        },
      });
      expect(a.anySelectorEnabled, isFalse);
    });

    test('no selectors block -> all enabled', () {
      final a = AppearanceConfig.fromJson({'appearance': {'home_style': 'dark'}});
      expect(a.homeStyle, 'dark');
      expect(a.anySelectorEnabled, isTrue);
    });
  });

  group('selector widgets (demo only)', () {
    Future<void> pumpSwitcher(WidgetTester tester, AppearanceConfig a) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeServiceProvider.overrideWithValue(_ConfigStoreService(a)),
          ],
          child: const MaterialApp(
            home: Scaffold(body: InputStyleSwitcher()),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('input selector hidden when disabled in config',
        (tester) async {
      await pumpSwitcher(
          tester, const AppearanceConfig(inputSelectorEnabled: false));
      expect(find.text('استایل ورودی‌ها (نمایشی)'), findsNothing);
    }, skip: !kDemoMode);

    testWidgets('input selector shown when enabled in config',
        (tester) async {
      await pumpSwitcher(tester, const AppearanceConfig());
      expect(find.text('استایل ورودی‌ها (نمایشی)'), findsOneWidget);
    }, skip: !kDemoMode);
  });
}

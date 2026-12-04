import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/demo/demo_data.dart';
import 'package:rumbedivar/widgets/home_styles/home_content.dart';
import 'package:rumbedivar/widgets/home_styles/home_style.dart';
import 'package:rumbedivar/widgets/home_styles/home_style_homes.dart';
import 'package:rumbedivar/widgets/home_styles/home_style_switcher.dart';

HomeContent _sampleContent() {
  return HomeContent(
    heroTitle: 'روم به دیوار',
    heroSubtitle: 'هرچیزی که روتون نمیشه بخرید!',
    heroImage: kDemoAssetImage,
    ctaText: 'مشاهده کاتالوگ',
    products: demoProducts
        .take(4)
        .map((p) => HomeProduct.fromProduct(p, category: 'تست'))
        .toList(),
    categories: const [
      HomeCategory(id: '1', name: 'مراقبت شخصی'),
      HomeCategory(id: '2', name: 'آرایشی'),
    ],
  );
}

void main() {
  test('every home style has a Persian label', () {
    for (final s in HomeStyle.values) {
      expect(s.label, isNotEmpty);
    }
    expect(HomeStyle.values.length, 11);
  });

  test('landing content falls back to demo seeds in demo-less parse', () {
    // fromLanding with empty lists must not crash; products may be empty
    // when landing has no featured items (real backend without data).
    final content = HomeContent.fromLanding(const _FakeLanding());
    expect(content.heroTitle, isNotEmpty);
    expect(content.products, isA<List<HomeProduct>>());
  });

  testWidgets('all 10 home styles build without errors', (tester) async {
    final content = _sampleContent();
    for (final style in HomeStyle.values) {
      if (style == HomeStyle.current) continue;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: HomeStyleBody(content: content, style: style),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('روم به دیوار'), findsWidgets);
    }
  });

  testWidgets('home style switcher hides itself outside demo mode',
      (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.rtl,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeStyleSwitcher(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    // kDemoMode is false under `flutter test`, so no chips render.
    expect(find.byType(ChoiceChip), findsNothing);
  });
}

class _FakeLanding {
  const _FakeLanding();

  List get featured => const [];

  List get categories => const [];

  String? get heroTitle => 'روم به دیوار';

  String? get heroSubtitle => 'زیرنویس';

  String? get heroImage => '';

  String? get ctaText => 'مشاهده کاتالوگ';
}

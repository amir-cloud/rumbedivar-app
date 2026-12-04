import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/demo/demo_data.dart';
import 'package:rumbedivar/widgets/product_cards/card_style.dart';
import 'package:rumbedivar/widgets/product_cards/card_style_switcher.dart';
import 'package:rumbedivar/widgets/product_cards/product_style_cards.dart';

void main() {
  test('every style has a Persian label', () {
    for (final s in ProductCardStyle.values) {
      expect(s.label, isNotEmpty);
    }
    expect(ProductCardStyle.values.length, 10);
  });

  testWidgets('all 10 card styles build without errors', (tester) async {
    final product = demoProducts.first;
    for (final style in ProductCardStyle.values) {
      await tester.pumpWidget(
        ProviderScope(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ProductStyleCard(
                    product: product,
                    style: style,
                    subtitle: 'تست',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text(product.name), findsWidgets);
    }
  });

  testWidgets('style switcher hides itself outside demo mode', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: CardStyleSwitcher(),
              ),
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

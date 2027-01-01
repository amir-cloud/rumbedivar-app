import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/models/product_colors.dart';
import 'package:rumbedivar/widgets/home_product_card.dart';

void main() {
  group('productColorsOf', () {
    test('direct hex list and known names', () {
      expect(
        productColorHexesOf({
          'colors': ['#D32F2F', 'آبی', 'red'],
        }),
        ['#D32F2F', '#1976D2'],
      );
    });

    test('color attribute options and variations', () {
      final hexes = productColorHexesOf({
        'attributes': {
          'pa_color': {
            'name': 'رنگ',
            'options': ['#388E3C', 'مشکی'],
          },
        },
        'variations': [
          {
            'attributes': {'attribute_pa_color': 'pink'},
          },
        ],
      });
      expect(hexes, ['#388E3C', '#212121', '#EC407A']);
    });

    test('short description strips HTML', () {
      expect(
        productShortDescriptionOf({'short_description': '<p>توضیح <b>کوتاه</b></p>'}),
        'توضیح کوتاه',
      );
    });
  });

  testWidgets('card shows rating, colors, badge + old price above bold price at bottom-left without short desc',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: SizedBox(
              width: 150,
              height: 208,
              child: HomeProductCard(
                width: 150,
                currency: 'تومان',
                onTap: () => tapped = true,
                product: const {
                  'id': 1,
                  'name': 'کرم تست',
                  'image': '',
                  'price': '80',
                  'regular_price': '100',
                  'on_sale': true,
                  'rating': 4.5,
                  'rating_count': 12,
                  'short_description': '<p>توضیح کوتاه محصول</p>',
                  'colors': ['#D32F2F', '#1976D2'],
                },
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('کرم تست'), findsOneWidget);
    expect(find.text('توضیح کوتاه محصول'), findsNothing);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);

    // Color swatches render as circles with the resolved colors.
    final swatch = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
          (w.decoration! as BoxDecoration).color == const Color(0xFFD32F2F),
    );
    expect(swatch, findsOneWidget);

    // Red percent badge above the main price, old price faded + thin strike.
    expect(find.text('٪20'), findsOneWidget);
    // Old price carries a very thin (0.5px) hairline drawn across it,
    // not a font strikethrough.
    final strike = tester.widget<ThinStrikeText>(find.byType(ThinStrikeText));
    expect(strike.text, '100');
    expect(strike.style.fontSize, 12);
    expect(strike.style.color!.a, lessThan(0.6));
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is ConstrainedBox &&
            w.constraints.minHeight == 0.5 &&
            w.constraints.maxHeight == 0.5,
      ),
      findsOneWidget,
    );

    // Price comes before the currency word.
    final price = tester.widget<Text>(find.text('80 تومان'));
    expect(price.style!.fontWeight, FontWeight.w800);

    // Badge + old price sit above the main price; all at the bottom-left.
    final priceTopLeft = tester.getTopLeft(find.text('80 تومان'));
    final badgeTopLeft = tester.getTopLeft(find.text('٪20'));
    expect(badgeTopLeft.dy, lessThan(priceTopLeft.dy));
    expect(priceTopLeft.dx, lessThan(75)); // left half of the 150px card

    await tester.tap(find.text('کرم تست'));
    expect(tapped, isTrue);
  });
}

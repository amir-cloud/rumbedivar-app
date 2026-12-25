import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/screens/search_page.dart';
import 'package:rumbedivar/widgets/search_hint.dart';
import 'package:rumbedivar/widgets/special_offers_slider.dart';

void main() {
  group('offer price helpers', () {
    test('detect discounted by flag and by prices (incl. Persian digits)', () {
      expect(isDiscountedOffer({'on_sale': true, 'price': '10'}), isTrue);
      expect(
        isDiscountedOffer(
            {'regular_price': '۲۴۹٬۰۰۰', 'sale_price': '۱۸۹٬۰۰۰'}),
        isTrue,
      );
      expect(
        isDiscountedOffer({'regular_price': '100', 'price': '100'}),
        isFalse,
      );
      expect(isDiscountedOffer({'price': '100'}), isFalse);
    });

    test('percent computed from regular vs sale/price', () {
      expect(
        discountPercentOf({'regular_price': '200', 'sale_price': '150'}),
        25,
      );
      expect(
        discountPercentOf({'regular_price': '80', 'price': '60'}),
        25,
      );
      expect(discountPercentOf({'price': '60'}), isNull);
    });

    test('card width shows exactly 2.5 cards', () {
      expect(specialOfferCardWidth(320), 120); // (320 - 2*10) / 2.5
      expect(specialOfferCardWidth(320, spacing: 0), 128);
    });
  });

  testWidgets('red RTL slider: header view-all, cards, last view-all card',
      (tester) async {
    var viewAllTaps = 0;
    Map<String, dynamic>? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SpecialOffersSlider(
            products: const [
              {
                'id': 1,
                'name': 'کرم الف',
                'image': '',
                'price': '80',
                'regular_price': '100',
                'sale_price': '80',
                'on_sale': true,
              },
              {
                'id': 2,
                'name': 'کرم ب',
                'image': '',
                'price': '60',
                'regular_price': '80',
              },
            ],
            currency: 'تومان',
            onViewAll: () => viewAllTaps++,
            onProductTap: (p) => tapped = p,
          ),
        ),
      ),
    );

    // Title + red box + horizontal RTL list with header & last-card actions.
    expect(find.text('تخفیفات ویژه'), findsOneWidget);
    expect(find.text('مشاهده همه'), findsNWidgets(2));
    expect(find.text('کرم الف'), findsOneWidget);
    expect(find.text('٪20'), findsOneWidget); // 100 -> 80
    final list = tester.widget<ListView>(find.byType(ListView));
    expect(list.scrollDirection, Axis.horizontal);

    // Both «مشاهده همه» icons (header button + last card) are RTL-aware:
    // arrow_forward (IconData.matchTextDirection) forced to RTL text
    // direction, so it renders pointing left. arrow_back would flip to
    // pointing right in RTL and must not be used here.
    expect(Icons.arrow_forward.matchTextDirection, isTrue);
    final viewAllIcons = tester
        .widgetList<Icon>(find.byIcon(Icons.arrow_forward))
        .toList();
    expect(viewAllIcons, hasLength(2));
    expect(
      viewAllIcons.every((i) => i.textDirection == TextDirection.rtl),
      isTrue,
    );

    // Header button (first «مشاهده همه»).
    await tester.tap(find.text('مشاهده همه').first);
    expect(viewAllTaps, 1);

    // Product card tap.
    await tester.tap(find.text('کرم الف'));
    expect(tapped?['id'], 1);

    // Last slide (final «مشاهده همه» card) also opens view-all.
    await tester.ensureVisible(find.text('مشاهده همه').last);
    await tester.pump();
    await tester.tap(find.text('مشاهده همه').last);
    expect(viewAllTaps, 2);
  });

  testWidgets('SearchPage(initialOnSale) loads only discounted products',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogServiceProvider.overrideWithValue(DemoCatalogService()),
          storeServiceProvider.overrideWithValue(DemoStoreService()),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SearchPage(initialOnSale: true)),
        ),
      ),
    );
    // Demo service delays ~350ms before resolving.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // A discounted demo product is listed…
    expect(find.text('کرم مرطوب‌کننده آلوئه‌ورا'), findsWidgets);
    // …and a full-price demo product is not in the initial viewport results.
    expect(find.text('شامپو بدن لاکچری'), findsNothing);
  });

  testWidgets('search page placeholder: brand words are not bold or pink',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogServiceProvider.overrideWithValue(DemoCatalogService()),
          storeServiceProvider.overrideWithValue(DemoStoreService()),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SearchPage()),
        ),
      ),
    );
    // Flush the demo boot delay (300ms) so no timers pend at teardown.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final rich = tester.widget<RichText>(
      find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText() == 'جستجو در روم به دیوار',
      ).first,
    );
    TextSpan? findSpan(InlineSpan span) {
      if (span is TextSpan) {
        if (span.text == 'روم به دیوار') return span;
        for (final child in span.children ?? const <InlineSpan>[]) {
          final found = findSpan(child);
          if (found != null) return found;
        }
      }
      return null;
    }

    final brandSpan = findSpan(rich.text);
    expect(brandSpan, isNotNull);
    expect(brandSpan!.text, 'روم به دیوار');
    // No style override on the search page either: not bold, not pink.
    expect(brandSpan.style, isNull);
  });

  testWidgets('plain search hint: brand words are not bold or pink',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TextField(
            decoration: InputDecoration(
              hint: Builder(
                builder: (context) => buildSearchHint(
                    context, const InputDecoration(),
                    highlightBrand: false),
              ),
            ),
          ),
        ),
      ),
    );

    final rich = tester.widget<RichText>(
      find.byWidgetPredicate(
        (w) =>
            w is RichText && w.text.toPlainText() == 'جستجو در روم به دیوار',
      ),
    );
    TextSpan? findSpan(InlineSpan span) {
      if (span is TextSpan) {
        if (span.text == 'روم به دیوار') return span;
        for (final child in span.children ?? const <InlineSpan>[]) {
          final found = findSpan(child);
          if (found != null) return found;
        }
      }
      return null;
    }

    final brandSpan = findSpan(rich.text);
    expect(brandSpan, isNotNull);
    // No style override: inherits the base hint style (not bold/pink).
    expect(brandSpan?.style, isNull);
  });
}

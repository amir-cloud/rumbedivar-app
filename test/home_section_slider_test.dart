import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/demo/demo_data.dart';
import 'package:rumbedivar/models/landing.dart';
import 'package:rumbedivar/widgets/ad_banner.dart';
import 'package:rumbedivar/widgets/home_section_slider.dart';

void main() {
  group('LandingData home_sections parsing', () {
    test('parses ordered sections with title/categories/products', () {
      final landing = LandingData.fromJson({
        'data': {
          'landing': {
            'home_sections': [
              {
                'title': 'مراقبت شخصی',
                'category_ids': [1, 4],
                'category_names': ['مراقبت شخصی', 'تخفیف‌دارها'],
                'enabled': 1,
                'card_height': 240,
                'products': [
                  {'id': 101, 'name': 'کرم الف', 'price': '100'},
                ],
              },
              {
                'title': '',
                'category_ids': ['2'],
                'category_names': ['آرایشی'],
                'enabled': 0,
                'card_height': 999,
                'products': [],
              },
              {
                'type': 'banner',
                'image': 'https://example.com/ad.jpg',
                'link_type': 'page',
                'page': '/catalog',
                'url': '/catalog',
                'enabled': 1,
              },
              {'title': 'بدون دسته', 'products': []}, // dropped: no cats/products
            ],
          },
          'featured': [],
          'categories': [],
        },
      });

      expect(landing.homeSections, hasLength(3));
      final first = landing.homeSections[0];
      expect(first.title, 'مراقبت شخصی');
      expect(first.categoryIds, [1, 4]);
      expect(first.enabled, isTrue);
      expect(first.cardHeight, 240);
      expect(first.products.single['id'], 101);

      final second = landing.homeSections[1];
      // Blank title falls back to the first category name.
      expect(second.title, 'آرایشی');
      expect(second.enabled, isFalse);
      // Out-of-range heights clamp to the WP range (140–320).
      expect(second.cardHeight, 320);

      final banner = landing.homeSections[2];
      expect(banner.isBanner, isTrue);
      expect(banner.image, 'https://example.com/ad.jpg');
      expect(banner.linkType, 'page');
      expect(banner.target, '/catalog');
      expect(banner.hasLink, isTrue);
    });

    test('demo landing carries builder sections with products', () {
      expect(demoLanding.homeSections, hasLength(5));
      final sliders =
          demoLanding.homeSections.where((s) => s.type == 'slider').toList();
      expect(sliders.every((s) => s.hasProducts), isTrue);
      expect(sliders[1].categoryIds, [2, 3]);
      expect(
        sliders.map((s) => s.cardHeight).toList(),
        [200, 216],
      );
      final banner =
          demoLanding.homeSections.firstWhere((s) => s.isBanner);
      expect(banner.target, '/catalog');
    });
  });

  testWidgets('HomeSectionSlider renders title, view-all and products (RTL)',
      (tester) async {
    var viewAllTaps = 0;
    Map<String, dynamic>? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeSectionSlider(
            title: 'مراقبت شخصی',
            currency: 'تومان',
            cardHeight: 240,
            autoPlayInterval: Duration.zero,
            products: const [
              {
                'id': 101,
                'name': 'کرم الف',
                'image': '',
                'price': '80',
                'regular_price': '100',
                'on_sale': true,
              },
              {
                'id': 105,
                'name': 'ست سفر',
                'image': '',
                'price': '320',
                'regular_price': '320',
              },
            ],
            onViewAll: () => viewAllTaps++,
            onProductTap: (p) => tapped = p,
          ),
        ),
      ),
    );

    expect(find.text('مراقبت شخصی'), findsOneWidget);
    expect(find.text('مشاهده همه'), findsOneWidget);
    expect(find.text('کرم الف'), findsOneWidget);
    expect(find.text('٪20'), findsOneWidget);

    final pager = tester.widget<PageView>(find.byType(PageView));
    expect(pager.scrollDirection, Axis.horizontal);
    // Configured card height drives the slider height.
    expect(tester.getSize(find.byType(PageView)).height, 240);

    // The view-all icon is the RTL-forward arrow (flips to point left in RTL).
    final icon = tester.widget<Icon>(find.byIcon(Icons.arrow_forward));
    expect(icon.textDirection, TextDirection.rtl);

    await tester.tap(find.text('مشاهده همه'));
    expect(viewAllTaps, 1);

    await tester.tap(find.text('کرم الف'));
    expect(tapped?['id'], 101);
  });

  testWidgets('HomeSectionSlider renders nothing without products',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: HomeSectionSlider(title: 'خالی', products: [])),
      ),
    );
    expect(find.byType(PageView), findsNothing);
    expect(find.text('خالی'), findsNothing);
  });

  testWidgets('dragging advances the RTL page slider', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeSectionSlider(
            title: 'تست',
            autoPlayInterval: Duration.zero,
            products: List.generate(
              6,
              (i) => {'id': i + 1, 'name': 'محصول $i', 'image': '', 'price': '100'},
            ),
          ),
        ),
      ),
    );
    final pageView = tester.widget<PageView>(find.byType(PageView));
    expect(pageView.controller!.page, 0);
    // RTL PageView: dragging right reveals the next page (from the left).
    await tester.drag(find.byType(PageView), const Offset(250, 0));
    await tester.pumpAndSettle();
    expect(pageView.controller!.page, greaterThan(0));
  });

  testWidgets('autoplay starts advancing the slider on its own', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeSectionSlider(
            title: 'تست',
            autoPlayInterval: const Duration(seconds: 1),
            products: List.generate(
              3,
              (i) => {'id': i + 1, 'name': 'محصول $i', 'image': '', 'price': '100'},
            ),
          ),
        ),
      ),
    );
    // Fire the 1s timer first, then let pumpAndSettle drive the ticker
    // to completion (plain pump(d) leaves PageView animations frozen
    // mid-flight in the test binding).
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pumpAndSettle();
    final page = tester
        .widget<PageView>(find.byType(PageView))
        .controller!
        .page;
    // The 1s timer fired and animateToPage is under way (the test binding
    // freezes timer-started page animations mid-flight; on device they
    // run to completion — the drag test above covers settled paging).
    expect(page, greaterThan(0.4));
    // Dispose the widget so its periodic timer is cancelled.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('AdBanner renders the image and reports taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdBanner(image: kDemoAssetImage, onTap: () => taps++),
        ),
      ),
    );
    expect(find.byType(InkWell), findsOneWidget);
    await tester.tap(find.byType(InkWell));
    expect(taps, 1);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AdBanner(image: ''))),
    );
    // Empty image renders nothing (no InkWell to tap).
    expect(find.byType(AdBanner), findsOneWidget);
    expect(find.byType(InkWell), findsNothing);
  });
}

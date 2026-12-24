import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/demo/demo_data.dart';
import 'package:rumbedivar/models/landing.dart';
import 'package:rumbedivar/widgets/home_slider.dart';

void main() {
  group('LandingData slider parsing', () {
    test('parses show_slider + slider_slides (page/url/none)', () {
      final landing = LandingData.fromJson({
        'data': {
          'landing': {
            'show_slider': 1,
            'slider_slides': [
              {
                'image': 'https://example.com/page.jpg',
                'link_type': 'page',
                'link_url': '',
                'page_id': 42,
                'page_url': 'https://example.com/about',
                'page_title': 'About',
                'url': 'https://example.com/about',
              },
              {
                'image': 'https://example.com/promo.jpg',
                'link_type': 'url',
                'link_url': '/catalog',
                'page_id': 0,
                'url': '/catalog',
              },
              {
                'image': 'https://example.com/plain.jpg',
                'link_type': 'none',
              },
              {'link_type': 'url', 'link_url': '/search'}, // no image: dropped
            ],
          },
          'featured': [],
          'categories': [],
        },
      });

      expect(landing.showSlider, isTrue);
      expect(landing.sliderSlides, hasLength(3));
      final page = landing.sliderSlides[0];
      expect(page.linkType, 'page');
      expect(page.pageId, 42);
      expect(page.pageTitle, 'About');
      expect(page.target, 'https://example.com/about');
      expect(landing.sliderSlides[1].target, '/catalog');
      expect(landing.sliderSlides[2].hasLink, isFalse);
    });

    test('defaults: hidden slider with no slides when keys absent', () {
      final landing = LandingData.fromJson(const {});
      expect(landing.showSlider, isFalse);
      expect(landing.sliderSlides, isEmpty);
    });

    test('demo landing carries demo slides', () {
      expect(demoLanding.showSlider, isTrue);
      expect(demoLanding.sliderSlides.length, greaterThanOrEqualTo(2));
    });
  });

  group('resolveSlideLink', () {
    test('in-app route stays internal', () {
      final t = resolveSlideLink(
          const HomeSlide(image: 'x.jpg', linkType: 'url', linkUrl: '/product/101'));
      expect(t.kind, SlideLinkKind.internal);
      expect(t.value, '/product/101');
    });

    test('absolute URL is external', () {
      final t = resolveSlideLink(const HomeSlide(
          image: 'x.jpg', linkType: 'page', pageUrl: 'https://example.com/about'));
      expect(t.kind, SlideLinkKind.external);
      expect(t.value, 'https://example.com/about');
    });

    test('bare domain and bare route are normalized', () {
      expect(
        resolveSlideLink(const HomeSlide(
                image: 'x', linkType: 'url', linkUrl: 'example.com/promo'))
            .value,
        'https://example.com/promo',
      );
      expect(
        resolveSlideLink(const HomeSlide(
                image: 'x', linkType: 'url', linkUrl: 'catalog'))
            .value,
        '/catalog',
      );
    });

    test('no target resolves to none', () {
      final t = resolveSlideLink(const HomeSlide(image: 'x.jpg'));
      expect(t.kind, SlideLinkKind.none);
    });
  });

  testWidgets('HomeSlider renders pages, dots and reports taps', (tester) async {
    HomeSlide? tapped;
    const slides = [
      HomeSlide(image: '', linkType: 'url', linkUrl: '/catalog'),
      HomeSlide(image: ''),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeSlider(
            slides: slides,
            autoPlayInterval: Duration.zero,
            onTap: (s) => tapped = s,
          ),
        ),
      ),
    );
    expect(find.byType(PageView), findsOneWidget);
    await tester.tap(find.byType(PageView));
    await tester.pump();
    expect(tapped, same(slides[0]));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('HomeSlider renders nothing without slides', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HomeSlider(slides: []))),
    );
    expect(find.byType(PageView), findsNothing);
  });
}

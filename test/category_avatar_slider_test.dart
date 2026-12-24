import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/demo/demo_data.dart';
import 'package:rumbedivar/models/landing.dart';
import 'package:rumbedivar/widgets/category_avatar_slider.dart';

void main() {
  group('LandingData categories block parsing', () {
    test('parses layout + resolved categories', () {
      final landing = LandingData.fromJson({
        'data': {
          'landing': {
            'home_sections': [
              {
                'type': 'categories',
                'title': 'دسته‌بندی‌ها',
                'category_ids': [1, 2],
                'layout': 'multi',
                'enabled': 1,
                'categories': [
                  {'id': 1, 'name': 'مراقبت شخصی', 'slug': 'personal-care', 'image': ''},
                  {'id': 2, 'name': 'آرایشی', 'slug': 'cosmetics', 'image': ''},
                ],
                'products': [],
              },
            ],
          },
          'featured': [],
          'categories': [],
        },
      });

      expect(landing.homeSections, hasLength(1));
      final section = landing.homeSections.single;
      expect(section.isCategories, isTrue);
      expect(section.isMultiRow, isTrue);
      expect(section.categories, hasLength(2));
      expect(section.categories.first['name'], 'مراقبت شخصی');
    });

    test('demo landing carries single + multi avatar blocks', () {
      final blocks =
          demoLanding.homeSections.where((s) => s.isCategories).toList();
      expect(blocks.map((s) => s.layout).toList(), ['single', 'multi']);
      expect(blocks.every((s) => s.categories.isNotEmpty), isTrue);
    });
  });

  testWidgets('single layout: horizontal avatar slider with title + tap',
      (tester) async {
    Map<String, dynamic>? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CategoryAvatarSlider(
            title: 'دسته‌بندی‌ها',
            layout: 'single',
            categories: const [
              {'id': 1, 'name': 'مراقبت شخصی', 'image': ''},
              {'id': 2, 'name': 'آرایشی', 'image': ''},
            ],
            onCategoryTap: (c) => tapped = c,
          ),
        ),
      ),
    );

    expect(find.text('دسته‌بندی‌ها'), findsOneWidget);
    expect(find.byType(ListView), findsOneWidget);
    expect(find.byType(GridView), findsNothing);
    expect(find.text('مراقبت شخصی'), findsOneWidget);

    await tester.tap(find.text('آرایشی'));
    expect(tapped?['id'], 2);
  });

  testWidgets('multi layout: two-row scrolling grid', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CategoryAvatarSlider(
            title: 'همه دسته‌ها',
            layout: 'multi',
            categories: List.generate(
              6,
              (i) => {'id': i + 1, 'name': 'دسته $i', 'image': ''},
            ),
          ),
        ),
      ),
    );

    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 2);
    expect(grid.scrollDirection, Axis.horizontal);
  });
}

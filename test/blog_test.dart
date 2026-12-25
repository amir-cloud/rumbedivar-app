import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/models/blog_post.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/widgets/blog_section.dart';

void main() {
  test('BlogPost.fromJson parses plugin fields and aliases', () {
    final p = BlogPost.fromJson(const {
      'id': 7,
      'title': 'عنوان نوشته',
      'excerpt': 'خلاصه',
      'content': '<p>متن کامل</p>',
      'date': '۱۴۰۳/۰۸/۱۲',
      'image': 'https://example.com/a.jpg',
      'author': 'مدیر',
      'link': 'https://example.com/post',
      'categories': ['مجله'],
    });
    expect(p.id, 7);
    expect(p.title, 'عنوان نوشته');
    expect(p.excerpt, 'خلاصه');
    expect(p.content, contains('متن کامل'));
    expect(p.image, contains('example.com'));
    expect(p.author, 'مدیر');
    expect(p.categories, ['مجله']);

    final aliased = BlogPost.fromJson(const {
      'id': '8',
      'thumbnail': 'https://example.com/b.jpg',
      'permalink': 'https://example.com/b',
      'category_names': ['خبرها'],
    });
    expect(aliased.id, 8);
    expect(aliased.image, contains('b.jpg'));
    expect(aliased.link, contains('/b'));
    expect(aliased.categories, ['خبرها']);
  });

  testWidgets('BlogSection shows demo posts and reports taps',
      (tester) async {
    int? tappedId;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          blogServiceProvider.overrideWithValue(DemoBlogService()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BlogSection(onPostTap: (id) => tappedId = id),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('وبلاگ'), findsOneWidget);
    expect(find.text('روتین مراقبت پوستی در فصل جدید'), findsOneWidget);
    expect(find.text('۱۴۰۳/۰۸/۱۲'), findsOneWidget);

    await tester.tap(find.text('روتین مراقبت پوستی در فصل جدید'));
    await tester.pump();
    expect(tappedId, 201);
  });
}

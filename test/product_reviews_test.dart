import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/screens/product_reviews_page.dart';
import 'package:rumbedivar/screens/submit_review_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        catalogServiceProvider.overrideWithValue(DemoCatalogService()),
        storeServiceProvider.overrideWithValue(DemoStoreService()),
      ],
      child: MaterialApp(home: page),
    ),
  );
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('reviews page lists all reviews with a submit button',
      (tester) async {
    await _pump(
      tester,
      const ProductReviewsPage(
          productId: 101, productName: 'کرم مرطوب‌کننده آلوئه‌ورا'),
    );

    expect(find.text('دیدگاه‌ها'), findsWidgets);
    expect(find.text('2 دیدگاه'), findsOneWidget);
    expect(find.textContaining('بافت سبک'), findsOneWidget);
    expect(find.text('سارا'), findsWidgets);
    expect(
      find.widgetWithText(ElevatedButton, 'ثبت دیدگاه'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('submit review page records rating and text', (tester) async {
    await _pump(
      tester,
      const SubmitReviewPage(
          productId: 101, productName: 'کرم مرطوب‌کننده آلوئه‌ورا'),
    );

    expect(find.text('ثبت دیدگاه'), findsWidgets);

    // Pick 4 stars, write the review, submit.
    await tester.tap(find.byIcon(Icons.star).at(3));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
        find.byType(TextFormField).first, 'نظر تستی من');
    final container = ProviderScope.containerOf(
        tester.element(find.widgetWithText(ElevatedButton, 'ثبت دیدگاه')));
    await tester.tap(find.widgetWithText(ElevatedButton, 'ثبت دیدگاه'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final mine = container.read(myReviewsProvider);
    expect(mine, hasLength(1));
    expect(mine.single.productId, 101);
    expect(mine.single.productName, 'کرم مرطوب‌کننده آلوئه‌ورا');
    expect(mine.single.rating, 4);
    expect(mine.single.content, 'نظر تستی من');
    expect(tester.takeException(), isNull);
  });
}

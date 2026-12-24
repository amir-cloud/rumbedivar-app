import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/screens/catalog_page.dart';

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        catalogServiceProvider.overrideWithValue(DemoCatalogService()),
      ],
      child: const MaterialApp(home: Scaffold(body: CatalogPage())),
    ),
  );
  // Demo categories resolve after a 300ms delay.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('search field filters categories by name', (tester) async {
    await _pump(tester);

    // All demo categories listed initially.
    expect(find.text('مراقبت شخصی'), findsOneWidget);
    expect(find.text('عطر و ادکلن'), findsOneWidget);

    // Typing filters the list down to matches only.
    await tester.enterText(find.byType(TextField), 'آرایش');
    await tester.pump();
    expect(find.text('آرایشی'), findsOneWidget);
    expect(find.text('مراقبت شخصی'), findsNothing);

    // No matches shows the empty-filter message.
    await tester.enterText(find.byType(TextField), 'ناموجودxyz');
    await tester.pump();
    expect(find.text('دسته‌بندی‌ای با این نام یافت نشد'), findsOneWidget);

    // Clear button restores the full list.
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pump();
    expect(find.text('مراقبت شخصی'), findsOneWidget);
    expect(find.text('عطر و ادکلن'), findsOneWidget);
  });
}

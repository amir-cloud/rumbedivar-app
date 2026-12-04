import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/widgets/button_styles/button_style_switcher.dart';
import 'package:rumbedivar/widgets/demo_settings_sheet.dart';
import 'package:rumbedivar/widgets/home_styles/home_style_switcher.dart';
import 'package:rumbedivar/widgets/input_styles/input_style_switcher.dart';
import 'package:rumbedivar/widgets/product_cards/card_style_switcher.dart';

void main() {
  testWidgets('demo settings sheet opens, composes, and dismisses',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: MaterialApp(
            home: Scaffold(
              body: _SheetHarness(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('باز کردن تنظیمات'));
    await tester.pumpAndSettle();
    expect(find.text('تنظیمات نمایشی'), findsWidgets);
    // All four switcher sections are composed in the sheet…
    expect(find.byType(HomeStyleSwitcher), findsOneWidget);
    expect(find.byType(CardStyleSwitcher), findsOneWidget);
    expect(find.byType(InputStyleSwitcher), findsOneWidget);
    expect(find.byType(AppButtonStyleSwitcher), findsOneWidget);
    // …but outside demo mode they render no chips.
    expect(find.byType(ChoiceChip), findsNothing);
    await tester.tap(find.text('تمام شد'));
    await tester.pumpAndSettle();
    expect(find.text('تنظیمات نمایشی'), findsNothing);
  });
}

class _SheetHarness extends StatelessWidget {
  const _SheetHarness();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ElevatedButton(
        onPressed: () => showDemoSettingsSheet(context),
        child: const Text('باز کردن تنظیمات'),
      ),
    );
  }
}

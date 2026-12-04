import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/widgets/button_styles/button_style.dart';
import 'package:rumbedivar/widgets/button_styles/button_style_switcher.dart';
import 'package:rumbedivar/widgets/button_styles/styled_button.dart';

Widget _harness(AppButtonStyle style, {VoidCallback? onPressed}) {
  return ProviderScope(
    overrides: [buttonStyleProvider.overrideWith((ref) => style)],
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        home: Scaffold(
          body: Center(
            child: StyledButton(
              label: 'ثبت سفارش',
              onPressed: onPressed ?? () {},
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('every button style has a Persian label', () {
    for (final s in AppButtonStyle.values) {
      expect(s.label, isNotEmpty);
    }
    expect(AppButtonStyle.values.length, 11);
  });

  testWidgets('all 10 styles render the label', (tester) async {
    for (final style in AppButtonStyle.values) {
      if (style == AppButtonStyle.current) continue;
      await tester.pumpWidget(_harness(style));
      await tester.pump();
      expect(find.text('ثبت سفارش'), findsWidgets);
    }
  });

  testWidgets('changing style restyles an already-built button',
      (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const Directionality(
          textDirection: TextDirection.rtl,
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: StyledButton(label: 'ثبت سفارش', onPressed: null),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    // Default (current) renders a Material button.
    expect(find.byType(ElevatedButton), findsOneWidget);
    // Switch style live: the same button must re-skin without rebuild.
    container.read(buttonStyleProvider.notifier).state =
        AppButtonStyle.gradient;
    await tester.pump();
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.text('ثبت سفارش'), findsOneWidget);
  });

  testWidgets('tap fires onPressed', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
        _harness(AppButtonStyle.gradient, onPressed: () => tapped++));
    await tester.pump();
    await tester.tap(find.text('ثبت سفارش'));
    await tester.pump();
    expect(tapped, 1);
  });

  testWidgets('button style switcher hides itself outside demo mode',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AppButtonStyleSwitcher(),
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

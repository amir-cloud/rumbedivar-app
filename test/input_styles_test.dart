import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/widgets/input_styles/input_style.dart';
import 'package:rumbedivar/widgets/input_styles/input_style_switcher.dart';
import 'package:rumbedivar/widgets/input_styles/styled_field.dart';

void main() {
  test('every input style has a Persian label', () {
    for (final s in InputStyle.values) {
      expect(s.label, isNotEmpty);
    }
    expect(InputStyle.values.length, 11);
  });

  test('decoration builds for every style', () {
    for (final s in InputStyle.values) {
      final d = StyledField.decoration(s,
          label: 'نام', hint: 'نام را وارد کنید', icon: Icons.person_outline);
      expect(d.hintText, 'نام را وارد کنید');
      if (s != InputStyle.current) {
        expect(d.border, isNotNull);
      }
    }
  });

  test('text style is readable on every surface', () {
    expect(StyledField.textStyle(InputStyle.current), isNull);
    expect(StyledField.textStyle(InputStyle.dark)?.color, Colors.white);
    expect(StyledField.textStyle(InputStyle.filled)?.color, isNotNull);
  });

  test('wrap only frames structural styles', () {
    const field = TextField();
    for (final s in InputStyle.values) {
      final w = StyledField.wrap(s, field);
      if (s == InputStyle.glass ||
          s == InputStyle.dark ||
          s == InputStyle.gradient) {
        expect(w, isA<Container>());
        expect(identical(w, field), isFalse);
      } else {
        expect(identical(w, field), isTrue);
      }
    }
  });

  testWidgets('input style switcher hides itself outside demo mode',
      (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.rtl,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: InputStyleSwitcher(),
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

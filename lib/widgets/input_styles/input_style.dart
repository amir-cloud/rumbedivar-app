import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The 10 text-input styles ported from the `flutter_text_input_styles`
/// pack, plus [InputStyle.current] which keeps each screen's own
/// decoration. In demo mode the user can switch between them live and the
/// choice re-skins every form (login, register, OTP, checkout, search,
/// profile); real builds use the server-chosen style
/// (config.appearance.input_style).
enum InputStyle {
  current,
  minimal,
  filled,
  outlined,
  accent,
  glass,
  pill,
  dark,
  gradient,
  compact,
  editorial,
}

extension InputStyleX on InputStyle {
  /// Server name → style, falling back to [InputStyle.current].
  static InputStyle fromName(String? name) => InputStyle.values.firstWhere(
        (e) => e.name == name,
        orElse: () => InputStyle.current,
      );

  String get label => switch (this) {
        InputStyle.current => 'پیش‌فرض',
        InputStyle.minimal => 'مینیمال خطی',
        InputStyle.filled => 'توپر نرم',
        InputStyle.outlined => 'قاب گرد',
        InputStyle.accent => 'قاب رنگی',
        InputStyle.glass => 'شیشه‌ای',
        InputStyle.pill => 'کپسولی',
        InputStyle.dark => 'تیره لوکس',
        InputStyle.gradient => 'قاب گرادیانی',
        InputStyle.compact => 'فشرده',
        InputStyle.editorial => 'چندخطی',
      };
}

/// Currently selected input style (demo switcher writes, forms read).
final inputStyleProvider =
    StateProvider<InputStyle>((ref) => InputStyle.current);

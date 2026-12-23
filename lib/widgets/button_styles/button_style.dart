import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The 10 button styles ported from the `flutter_buttons` pack, plus
/// [AppButtonStyle.current] which keeps each screen's own button.
/// In demo mode the user can switch between them live and the primary
/// call-to-action buttons (login, register, OTP, checkout) re-skin;
/// real builds use the server-chosen style (config.appearance.button_style).
enum AppButtonStyle {
  current,
  elevated,
  filled,
  outlined,
  text,
  gradient,
  pill,
  neumorphic,
  push3d,
  neon,
  loading,
}

extension AppButtonStyleX on AppButtonStyle {
  /// Server name → style, falling back to [AppButtonStyle.current].
  static AppButtonStyle fromName(String? name) =>
      AppButtonStyle.values.firstWhere(
        (e) => e.name == name,
        orElse: () => AppButtonStyle.current,
      );

  String get label => switch (this) {
        AppButtonStyle.current => 'پیش‌فرض',
        AppButtonStyle.elevated => 'برجسته',
        AppButtonStyle.filled => 'توپر',
        AppButtonStyle.outlined => 'خط‌دار',
        AppButtonStyle.text => 'متنی',
        AppButtonStyle.gradient => 'گرادیانی',
        AppButtonStyle.pill => 'کپسولی آیکون‌دار',
        AppButtonStyle.neumorphic => 'نئومورفیک',
        AppButtonStyle.push3d => 'سه‌بعدی',
        AppButtonStyle.neon => 'نئونی',
        AppButtonStyle.loading => 'لودینگ',
      };
}

/// Currently selected button style (demo switcher writes, CTAs read).
final buttonStyleProvider =
    StateProvider<AppButtonStyle>((ref) => AppButtonStyle.current);

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The 10 home-page styles ported from the `flutter_shopping_home_styles`
/// pack, plus [HomeStyle.current] which keeps the existing landing-driven
/// home. In demo mode the user can switch between them live; real builds
/// always use [HomeStyle.current].
enum HomeStyle {
  current,
  minimal,
  elevated,
  outlined,
  glass,
  ecommerce,
  horizontal,
  dark,
  gradient,
  compact,
  editorial,
}

extension HomeStyleX on HomeStyle {
  String get label => switch (this) {
        HomeStyle.current => 'خانه فعلی',
        HomeStyle.minimal => 'مینیمال',
        HomeStyle.elevated => 'برجسته',
        HomeStyle.outlined => 'قاب‌دار',
        HomeStyle.glass => 'شیشه‌ای',
        HomeStyle.ecommerce => 'فروشگاهی',
        HomeStyle.horizontal => 'افقی',
        HomeStyle.dark => 'تیره لوکس',
        HomeStyle.gradient => 'گرادیانی',
        HomeStyle.compact => 'فشرده',
        HomeStyle.editorial => 'مجله‌ای',
      };
}

/// Currently selected home style (demo switcher writes, home reads).
final homeStyleProvider =
    StateProvider<HomeStyle>((ref) => HomeStyle.current);

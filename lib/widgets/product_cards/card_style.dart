import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The 10 product-card styles ported from the `flutter_product_cards` pack.
/// In demo mode the user can switch between them live; real builds use
/// [ProductCardStyle.ecommerce].
enum ProductCardStyle {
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

extension ProductCardStyleX on ProductCardStyle {
  /// Server name → style, falling back to [ProductCardStyle.ecommerce].
  static ProductCardStyle fromName(String? name) =>
      ProductCardStyle.values.firstWhere(
        (e) => e.name == name,
        orElse: () => ProductCardStyle.ecommerce,
      );

  String get label => switch (this) {
        ProductCardStyle.minimal => 'مینیمال',
        ProductCardStyle.elevated => 'برجسته',
        ProductCardStyle.outlined => 'قاب‌دار',
        ProductCardStyle.glass => 'شیشه‌ای',
        ProductCardStyle.ecommerce => 'فروشگاهی',
        ProductCardStyle.horizontal => 'افقی',
        ProductCardStyle.dark => 'تیره لوکس',
        ProductCardStyle.gradient => 'گرادیانی',
        ProductCardStyle.compact => 'فشرده',
        ProductCardStyle.editorial => 'مجله‌ای',
      };
}

/// Currently selected card style (demo switcher writes, grids read).
final productCardStyleProvider =
    StateProvider<ProductCardStyle>((ref) => ProductCardStyle.ecommerce);

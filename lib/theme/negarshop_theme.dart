// Negarshop single-product design tokens ported from
// wp-content/themes/negarshop (woocommerce/content-single-product.php +
// single-product/custom-*.php + framework/design-tokens/colors.php).
//
// Web layout mirrored in Flutter (mobile-first, RTL):
//  product-header -> gallery column (sticky) + details column
//    details -> title-box + [content | cart-box sticky] + footer-features
//  related + short-description
//  tabs (description/attributes/reviews/Q&A) + sidebar cart-box
//
// Brand color stays Rumbedivar pink (#C30960) already used across the app;
// secondary/semantic tokens come from negarshop framework/design-tokens.
import 'package:flutter/material.dart';

/// Negarshop semantic palette (framework/design-tokens/colors.php + app brand).
class NegarColors {
  NegarColors._();

  static const brand = Color(0xFFC30960);
  static const brandDark = Color(0xFF8A2453);
  static const brandSoft = Color(0xFFFDE7F1);
  static const brandSoft2 = Color(0xFFF3E4EC);

  static const primary = Color(0xFF4F46E5);
  static const secondary = Color(0xFF06B6D4);
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
  static const sale = Color(0xFFE11D48);
  static const dark = Color(0xFF1F2937);
  static const light = Color(0xFFF9FAFB);

  static const pageBg = Color(0xFFF6F7F9);
  static const cardBg = Colors.white;
  static const cardBorder = Color(0xFFEDEEF2);
  static const galleryBg = Color(0xFFF6F7F9);
  static const chipBg = Color(0xFFF1F2F6);
  static const star = Color(0xFFF59E0B);
  static const inStock = Color(0xFF16A34A);
  static const outStock = Color(0xFFDC2626);
  static const muted = Color(0xFF6B7280);
}

Color? parseHexColor(String? value) {
  if (value == null) return null;
  final hex = value.trim().replaceFirst('#', '');
  if (!RegExp(r'^(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$')
      .hasMatch(hex)) {
    return null;
  }
  final normalized = hex.length == 3
      ? hex.split('').map((digit) => '$digit$digit').join()
      : hex;
  final colorValue = int.parse(normalized, radix: 16);
  return Color(normalized.length == 6 ? 0xFF000000 | colorValue : colorValue);
}

class NegarRadii {
  NegarRadii._();
  static const card = 16.0;
  static const inner = 12.0;
  static const pill = 999.0;
}

class NegarShadows {
  NegarShadows._();
  static List<BoxShadow> get card => const [
        BoxShadow(
          color: Color(0x0F1F2937),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ];
}

/// Shared card decoration matching negarshop `.product-cart-box`,
/// `.product-title-wrapper`, gallery column cards.
BoxDecoration negarCardDecoration({Color? bg}) => BoxDecoration(
      color: bg ?? NegarColors.cardBg,
      borderRadius: BorderRadius.circular(NegarRadii.card),
      border: Border.all(color: NegarColors.cardBorder),
      boxShadow: NegarShadows.card,
    );

/// Strip simple HTML tags from Woo short/long descriptions for Text widgets.
String negarStripHtml(String html) {
  if (html.isEmpty) return '';
  var s = html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</(p|div|li|h[1-6]|tr)>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '');
  s = s
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#038;', '&')
      .replaceAll('&#8217;', '’');
  // Collapse 3+ newlines.
  s = s.replaceAll(RegExp(r'\n\s*\n\s*\n+'), '\n\n').trim();
  return s;
}

/// Try to parse Woo price strings ("120000", "120,000 تومان", Persian digits).
double? negarParsePrice(String raw) {
  if (raw.trim().isEmpty || raw.trim() == '-') return null;
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  var s = raw;
  for (var i = 0; i < fa.length; i++) {
    s = s.replaceAll(fa[i], '$i');
  }
  final cleaned = s.replaceAll(RegExp(r'[^0-9.]'), '');
  if (cleaned.isEmpty) return null;
  return double.tryParse(cleaned);
}

/// Discount percent from regular/sale (e.g. 25 -> "۲۵٪"). Null when not on sale.
int? negarDiscountPercent(String regular, String sale) {
  final r = negarParsePrice(regular);
  final s = negarParsePrice(sale.isNotEmpty ? sale : regular);
  if (r == null || r <= 0 || s == null || s >= r) return null;
  return ((r - s) / r * 100).round();
}

/// Price/image helpers for landing product maps ({id, name, image/images,
/// price, regular_price, sale_price, on_sale}). Pure Dart, shared by the
/// home rails and cards.
library;

/// Parses a raw price (num, Latin or Persian/Arabic digits, with thousand
/// separators) into a number; null when unparseable/empty.
double? parseOfferPrice(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is! String) return null;
  var s = v.trim();
  if (s.isEmpty) return null;
  const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll(digits[i], '$i').replaceAll(arabicDigits[i], '$i');
  }
  s = s.replaceAll(RegExp(r'[^0-9.]'), '');
  if (s.isEmpty) return null;
  return double.tryParse(s);
}

bool _truthy(dynamic v) =>
    v == true || v == 1 || v == '1' || v?.toString().toLowerCase() == 'true';

/// Whole-percent discount of a landing product map, or null when the
/// regular/sale prices do not make sense.
int? discountPercentOf(Map<String, dynamic> p) {
  final regular = parseOfferPrice(p['regular_price'] ?? p['regularPrice']);
  final sale = parseOfferPrice(
      (p['sale_price'] ?? p['salePrice'] ?? '').toString().isNotEmpty
          ? (p['sale_price'] ?? p['salePrice'])
          : p['price']);
  if (regular == null || sale == null || regular <= 0 || sale >= regular) {
    return null;
  }
  return ((regular - sale) / regular * 100).round();
}

bool isDiscountedOffer(Map<String, dynamic> p) {
  if (_truthy(p['on_sale'] ?? p['onSale'])) return true;
  return discountPercentOf(p) != null;
}

/// Card width so exactly 2.5 cards peek in [viewportWidth]
/// (2 full cards, 2 gaps, then half of the third).
double specialOfferCardWidth(double viewportWidth, {double spacing = 10.0}) =>
    (viewportWidth - spacing * 2) / 2.5;

String landingProductImage(Map<String, dynamic> p) {
  final direct = '${p['image'] ?? ''}';
  if (direct.isNotEmpty) return direct;
  final images = p['images'];
  if (images is List && images.isNotEmpty) {
    final first = images.first;
    if (first is Map && first['src'] != null) return '${first['src']}';
    return '$first';
  }
  if (images is Map && images['src'] != null) return '${images['src']}';
  return images?.toString() ?? '';
}

String landingProductSalePrice(Map<String, dynamic> p) {
  final sale = '${p['sale_price'] ?? p['salePrice'] ?? ''}';
  if (sale.isNotEmpty) return sale;
  return '${p['price'] ?? ''}';
}

String landingProductRegularPrice(Map<String, dynamic> p) =>
    '${p['regular_price'] ?? p['regularPrice'] ?? ''}';

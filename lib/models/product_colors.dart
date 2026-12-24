import 'dart:ui' show Color;

/// Known color names (English + Persian) → hex, used to render swatches
/// when the API/WP only carries option names/slugs instead of hex values.
const Map<String, String> kProductColorNames = {
  'red': '#D32F2F',
  'قرمز': '#D32F2F',
  'blue': '#1976D2',
  'آبی': '#1976D2',
  'green': '#388E3C',
  'سبز': '#388E3C',
  'black': '#212121',
  'مشکی': '#212121',
  'white': '#FAFAFA',
  'سفید': '#FAFAFA',
  'yellow': '#FBC02D',
  'زرد': '#FBC02D',
  'pink': '#EC407A',
  'صورتی': '#EC407A',
  'purple': '#7B1FA2',
  'بنفش': '#7B1FA2',
  'orange': '#F57C00',
  'نارنجی': '#F57C00',
  'brown': '#795548',
  'قهوه‌ای': '#795548',
  'قهوه ای': '#795548',
  'gray': '#9E9E9E',
  'grey': '#9E9E9E',
  'خاکستری': '#9E9E9E',
  'gold': '#C9A227',
  'طلایی': '#C9A227',
  'silver': '#BDBDBD',
  'نقره‌ای': '#BDBDBD',
  'beige': '#D7CCC8',
  'کرم': '#D7CCC8',
};

Color? colorFromHex(String hex) {
  var s = hex.trim();
  if (s.startsWith('#')) s = s.substring(1);
  if (s.startsWith('0x') || s.startsWith('0X')) s = s.substring(2);
  if (s.length == 6) s = 'FF$s';
  if (s.length != 8) return null;
  final value = int.tryParse(s, radix: 16);
  return value == null ? null : Color(value);
}

/// Resolves one raw color value (hex string, known name/slug, ARGB int,
/// or a {hex|color|value|name} map) to a normalized '#RRGGBB' string.
String? productColorHexOf(dynamic v) {
  if (v is int) {
    final hex = v.toRadixString(16).padLeft(8, '0').toUpperCase();
    return '#${hex.substring(2)}';
  }
  if (v is Map) {
    final inner = v['hex'] ?? v['color'] ?? v['value'] ?? v['name'];
    return inner == null ? null : productColorHexOf(inner);
  }
  if (v is! String) return null;
  final s = v.trim();
  if (s.isEmpty) return null;
  if (colorFromHex(s) != null) {
    var h = s.replaceFirst('#', '').replaceFirst(RegExp(r'^0[xX]'), '');
    if (h.length == 8) h = h.substring(2);
    return '#${h.toUpperCase()}';
  }
  return kProductColorNames[s.toLowerCase()] ?? kProductColorNames[s];
}

bool _isColorKey(String key, dynamic name) {
  final k = key.toLowerCase();
  final n = '$name'.toLowerCase();
  return k.contains('color') ||
      k.contains('colour') ||
      k == 'pa_color' ||
      n.contains('color') ||
      n.contains('رنگ');
}

/// Hex colors carried by a landing/product map, from (in order) a direct
/// `colors`/`color` list, color attributes (options), or variation
/// attributes. De-duplicated, capped at 6.
List<String> productColorHexesOf(Map<String, dynamic> source) {
  final out = <String>[];
  void add(dynamic v) {
    final hex = productColorHexOf(v);
    if (hex != null && !out.contains(hex) && out.length < 6) out.add(hex);
  }

  final direct = source['colors'] ?? source['color'];
  if (direct is List) {
    direct.forEach(add);
  } else if (direct != null) {
    add(direct);
  }

  final attributes = source['attributes'];
  if (attributes is Map) {
    attributes.forEach((key, value) {
      if (value is Map && _isColorKey('$key', value['name'])) {
        final options = value['options'];
        if (options is List) options.forEach(add);
      } else if (_isColorKey('$key', '')) {
        if (value is List) {
          value.forEach(add);
        } else {
          add(value);
        }
      }
    });
  }

  final variations = source['variations'];
  if (variations is List) {
    for (final variation in variations) {
      if (variation is Map && variation['attributes'] is Map) {
        (variation['attributes'] as Map).forEach((key, value) {
          if (_isColorKey('$key', '')) add(value);
        });
      }
    }
  }
  return out;
}

List<Color> productColorsOf(Map<String, dynamic> source) => productColorHexesOf(source)
    .map(colorFromHex)
    .whereType<Color>()
    .toList();

/// Short description for cards: short_description/shortDescription/subtitle,
/// HTML-stripped and whitespace-collapsed.
String productShortDescriptionOf(Map<String, dynamic> source) {
  final raw = '${source['short_description'] ?? source['shortDescription'] ?? source['subtitle'] ?? ''}';
  final stripped = raw.replaceAll(RegExp(r'<[^>]*>'), ' ');
  return stripped.replaceAll(RegExp(r'\s+'), ' ').trim();
}

double productRatingOf(Map<String, dynamic> source) {
  final v = source['rating'] ?? source['average_rating'];
  if (v is num) return v.toDouble();
  return double.tryParse('$v') ?? 0;
}

int productRatingCountOf(Map<String, dynamic> source) {
  final v = source['rating_count'] ?? source['review_count'] ?? 0;
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? 0;
}

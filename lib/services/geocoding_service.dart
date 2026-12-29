import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/iran_regions.dart';

/// A place resolved from coordinates or a text query, with the address
/// parts the address form auto-fills: province (استان), city (شهر) and
/// neighborhood (محله) — normalized to the app's iran_regions lists
/// whenever the provider returns a recognizable name.
class GeocodedPlace {
  final String displayName;
  final String state;
  final String city;
  final String neighborhood;
  final String postcode;
  final String road;
  final double? lat;
  final double? lng;

  const GeocodedPlace({
    this.displayName = '',
    this.state = '',
    this.city = '',
    this.neighborhood = '',
    this.postcode = '',
    this.road = '',
    this.lat,
    this.lng,
  });

  Map<String, dynamic> toAddressMap() => {
        if (state.isNotEmpty) 'state': state,
        if (city.isNotEmpty) 'city': city,
        if (neighborhood.isNotEmpty) 'neighborhood': neighborhood,
        if (postcode.isNotEmpty) 'postcode': postcode,
        if (road.isNotEmpty) 'road': road,
      };

  bool get isEmpty =>
      displayName.isEmpty &&
      state.isEmpty &&
      city.isEmpty &&
      neighborhood.isEmpty;

  GeocodedPlace copyWith({double? lat, double? lng}) => GeocodedPlace(
        displayName: displayName,
        state: state,
        city: city,
        neighborhood: neighborhood,
        postcode: postcode,
        road: road,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
      );
}

/// Strips administrative prefixes («استان تهران» → «تهران») and matches
/// against the known province list when possible.
String normalizeProvince(String raw) {
  var s = raw.trim();
  for (final prefix in const ['استان ', 'استان‌']) {
    if (s.startsWith(prefix)) s = s.substring(prefix.length).trim();
  }
  for (final p in kIranProvinces) {
    if (p == s) return p;
  }
  return s;
}

/// Matches a provider city name to the known city list of its province
/// (exact match after prefix stripping); otherwise returns it trimmed.
String normalizeCity(String raw, String province) {
  var s = raw.trim();
  for (final prefix in const ['شهرستان ', 'شهرستان‌', 'شهر ']) {
    if (s.startsWith(prefix)) s = s.substring(prefix.length).trim();
  }
  for (final c in citiesOfProvince(province)) {
    if (c == s) return c;
  }
  return s;
}

/// Reverse geocoding (point → province/city/neighborhood) + text search.
///
/// Provider priority for reverse:
///  1. Neshan v5 (Iran-native data incl. neighborhood; needs an API key
///     from server config `maps.neshan_api_key` or --dart-define).
///  2. OpenStreetMap Nominatim (keyless fallback, patchier Iran data).
/// Search stays on Nominatim (Neshan search is category-oriented).
class GeocodingService {
  GeocodingService({String? neshanApiKey, http.Client? client})
      : _neshanKey = (neshanApiKey ?? '').trim(),
        _client = client ?? http.Client();

  final String _neshanKey;
  final http.Client _client;

  /// Release the underlying HTTP client (wired to Riverpod onDispose).
  void close() => _client.close();

  static const _timeout = Duration(seconds: 8);
  static const _ua = {'User-Agent': 'rumbedivar-app'};

  bool get hasNeshanKey => _neshanKey.isNotEmpty;

  Future<GeocodedPlace?> reverse(double lat, double lng) async {
    if (hasNeshanKey) {
      try {
        final place = await _reverseNeshan(lat, lng);
        if (place != null && !place.isEmpty) return place;
      } catch (_) {
        // Fall through to Nominatim.
      }
    }
    return _reverseNominatim(lat, lng);
  }

  Future<List<GeocodedPlace>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'format': 'jsonv2',
      'limit': '5',
      'accept-language': 'fa',
      'addressdetails': '1',
      'q': q,
    });
    final res = await _client.get(uri, headers: _ua).timeout(_timeout);
    if (res.statusCode != 200) return const [];
    final decoded = jsonDecode(res.body);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(parseNominatimResult)
        .where((p) => p.lat != null && p.lng != null)
        .toList(growable: false);
  }

  Future<GeocodedPlace?> _reverseNeshan(double lat, double lng) async {
    final uri = Uri.https('api.neshan.org', '/v5/reverse', {
      'lat': '$lat',
      'lng': '$lng',
    });
    final res = await _client
        .get(uri, headers: {..._ua, 'Api-Key': _neshanKey}).timeout(_timeout);
    if (res.statusCode != 200) return null;
    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) return null;
    return parseNeshanReverse(decoded);
  }

  Future<GeocodedPlace?> _reverseNominatim(double lat, double lng) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': '$lat',
      'lon': '$lng',
      'accept-language': 'fa',
      'addressdetails': '1',
    });
    final res = await _client.get(uri, headers: _ua).timeout(_timeout);
    if (res.statusCode != 200) return null;
    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) return null;
    if (decoded['error'] != null) return null;
    return parseNominatimResult(decoded);
  }

  /// Neshan v5/reverse payload → normalized place.
  /// Example: {state:"استان تهران", city:"تهران", neighbourhood:"فاطمي",
  ///           formatted_address:"...", county:"شهرستان تهران", ...}
  static GeocodedPlace parseNeshanReverse(Map<String, dynamic> j) {
    final province = normalizeProvince('${j['state'] ?? ''}');
    final cityRaw = ('${j['city'] ?? ''}').trim();
    final neighborhood =
        ('${j['neighbourhood'] ?? j['neighborhood'] ?? ''}').trim();
    return GeocodedPlace(
      displayName: ('${j['formatted_address'] ?? ''}').trim(),
      state: province,
      city: cityRaw.isEmpty
          ? ('${j['village'] ?? ''}').trim()
          : normalizeCity(cityRaw, province),
      neighborhood: neighborhood,
      road: ('${j['route_name'] ?? ''}').trim(),
    );
  }

  /// Nominatim search/reverse item → normalized place.
  /// address{} keys vary by area: state/city/town/village/suburb/
  /// neighbourhood/quarter/city_district/postcode/road.
  static GeocodedPlace parseNominatimResult(Map<String, dynamic> j) {
    final addr = j['address'] is Map
        ? Map<String, dynamic>.from(j['address'] as Map)
        : const <String, dynamic>{};
    String f(String key) => ('${addr[key] ?? ''}').trim();
    final province = normalizeProvince(f('state'));
    final cityRaw = f('city').isNotEmpty
        ? f('city')
        : f('town').isNotEmpty
            ? f('town')
            : f('village');
    final neighborhood = [
      f('neighbourhood'),
      f('suburb'),
      f('quarter'),
      f('city_district'),
      f('district'),
    ].firstWhere((v) => v.isNotEmpty, orElse: () => '');
    return GeocodedPlace(
      displayName: ('${j['display_name'] ?? ''}').trim(),
      state: province,
      city: normalizeCity(cityRaw, province),
      neighborhood: neighborhood,
      postcode: f('postcode'),
      road: f('road'),
      lat: double.tryParse('${j['lat'] ?? ''}'),
      lng: double.tryParse('${j['lon'] ?? ''}'),
    );
  }
}

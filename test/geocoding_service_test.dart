import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rumbedivar/services/geocoding_service.dart';

const _neshanSample = {
  'status': 'OK',
  'formatted_address': 'تهران، دکتر فاطمی، حجاب، سازمان آب، بین دائمی و عبداله زاده',
  'route_name': 'سازمان آب',
  'route_type': 'secondary',
  'neighbourhood': 'فاطمي',
  'city': 'تهران',
  'state': 'استان تهران',
  'place': null,
  'municipality_zone': '6',
  'in_traffic_zone': true,
  'in_odd_even_zone': true,
  'village': null,
  'county': 'شهرستان تهران',
  'district': 'بخش مرکزی شهرستان تهران',
};

const _nominatimSample = {
  'display_name': 'تهران، ایران',
  'lat': '35.6892',
  'lon': '51.3890',
  'address': {
    'state': 'استان تهران',
    'county': 'شهرستان تهران',
    'city': 'تهران',
    'suburb': 'انقلاب',
    'postcode': '14155',
    'road': 'خیابان انقلاب اسلامی',
    'country': 'ایران',
  },
};

void main() {
  group('normalizeProvince/City', () {
    test('strips استان prefix and matches known list', () {
      expect(normalizeProvince('استان تهران'), 'تهران');
      expect(normalizeProvince('تهران'), 'تهران');
      expect(normalizeProvince('  خراسان رضوی '), 'خراسان رضوی');
      expect(normalizeProvince('سرزمین ناشناخته'), 'سرزمین ناشناخته');
    });

    test('strips شهرستان prefix and matches city list', () {
      expect(normalizeCity('تهران', 'تهران'), 'تهران');
      expect(normalizeCity('شهرستان تهران', 'تهران'), 'تهران');
      expect(normalizeCity('شهریار', 'تهران'), 'شهریار');
      expect(normalizeCity('شهر ناشناخته', 'تهران'), 'ناشناخته');
    });
  });

  group('parseNeshanReverse', () {
    test('docs sample: استان/شهر/محله normalized', () {
      final p = GeocodingService.parseNeshanReverse(_neshanSample);
      expect(p.state, 'تهران');
      expect(p.city, 'تهران');
      expect(p.neighborhood, 'فاطمي');
      expect(p.road, 'سازمان آب');
      expect(p.displayName, contains('فاطمی'));
      expect(p.toAddressMap()['neighborhood'], 'فاطمي');
    });
  });

  group('parseNominatimResult', () {
    test('extracts state/city/neighborhood/postcode', () {
      final p = GeocodingService.parseNominatimResult(_nominatimSample);
      expect(p.state, 'تهران');
      expect(p.city, 'تهران');
      expect(p.neighborhood, 'انقلاب');
      expect(p.postcode, '14155');
      expect(p.lat, 35.6892);
      expect(p.lng, 51.3890);
    });
  });

  group('GeocodingService.reverse priority', () {
    MockClient router({
      required void Function(String host) onCall,
      int neshanStatus = 200,
    }) {
      return MockClient((request) async {
        onCall(request.url.host);
        if (request.url.host == 'api.neshan.org') {
          // Key must travel in the Api-Key header, never the URL.
          expect(request.headers['Api-Key'], 'test-key');
          return http.Response(
              jsonEncode(neshanStatus == 200 ? _neshanSample : {'status': 'x'}),
              neshanStatus,
              headers: {'content-type': 'application/json'});
        }
        return http.Response(jsonEncode(_nominatimSample), 200,
            headers: {'content-type': 'application/json'});
      });
    }

    test('Neshan first when key configured', () async {
      final hosts = <String>[];
      final svc = GeocodingService(
          neshanApiKey: 'test-key', client: router(onCall: hosts.add));
      final place = await svc.reverse(35.7, 51.4);
      expect(place, isNotNull);
      expect(place!.neighborhood, 'فاطمي');
      expect(hosts, ['api.neshan.org']);
    });

    test('falls back to Nominatim when Neshan fails', () async {
      final hosts = <String>[];
      final svc = GeocodingService(
          neshanApiKey: 'test-key',
          client: router(onCall: hosts.add, neshanStatus: 403));
      final place = await svc.reverse(35.7, 51.4);
      expect(place, isNotNull);
      expect(place!.neighborhood, 'انقلاب');
      expect(hosts, ['api.neshan.org', 'nominatim.openstreetmap.org']);
    });

    test('no key: Neshan is never called', () async {
      final hosts = <String>[];
      final svc = GeocodingService(client: router(onCall: hosts.add));
      final place = await svc.reverse(35.7, 51.4);
      expect(place!.neighborhood, 'انقلاب');
      expect(hosts, ['nominatim.openstreetmap.org']);
    });
  });

  group('GeocodingService.search', () {
    test('parses Nominatim results into places', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'nominatim.openstreetmap.org');
        expect(request.url.queryParameters['q'], 'تهران');
        return http.Response(jsonEncode([_nominatimSample]), 200,
            headers: {'content-type': 'application/json'});
      });
      final svc = GeocodingService(client: client);
      final results = await svc.search('تهران');
      expect(results, hasLength(1));
      expect(results.single.city, 'تهران');
      expect(results.single.neighborhood, 'انقلاب');
    });

    test('empty query short-circuits', () async {
      final svc = GeocodingService(
          client: MockClient((_) async => throw StateError('no call')));
      expect(await svc.search('  '), isEmpty);
    });
  });
}

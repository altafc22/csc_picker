import 'dart:convert';

import 'package:csc_picker_map/csc_picker_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

void main() {
  const point = LatLng(25.2, 55.27);

  group('Nominatim', () {
    test('asks in English, says who it is, and reads the answer', () async {
      late http.Request sent;
      final geocoder = NominatimGeocoder(
        userAgent: 'my.app',
        client: MockClient((request) async {
          sent = request;
          return json({
            'display_name': 'Via Roma 1, Siena, Toscana, Italy',
            'address': {
              'house_number': '1',
              'road': 'Via Roma',
              'suburb': 'Centro',
              'city': 'Siena',
              'county': 'Siena',
              'ISO3166-2-lvl6': 'IT-SI',
              'state': 'Tuscany',
              'ISO3166-2-lvl4': 'IT-52',
              'postcode': '53100',
              'country': 'Italy',
              'country_code': 'it',
            },
          });
        }),
      );
      final place = (await geocoder.reverse(point))!;
      expect(sent.url.path, '/reverse');
      expect(sent.url.queryParameters['lat'], '25.200000');
      expect(sent.url.queryParameters['accept-language'], 'en');
      expect(sent.headers['User-Agent'], 'my.app');
      expect(place.countryCode, 'IT');
      expect(place.stateCodes, ['IT-52', 'IT-SI']);
      expect(place.cityNames, ['Siena']);
      expect(place.street, '1 Via Roma');
      expect(place.postcode, '53100');
    });

    test('has no address at sea', () async {
      final geocoder = NominatimGeocoder(
        userAgent: 'my.app',
        client: MockClient((_) async => json({'error': 'Unable to geocode'})),
      );
      expect(await geocoder.reverse(point), isNull);
    });

    test('keeps to one request per second', () async {
      final times = <DateTime>[];
      final geocoder = NominatimGeocoder(
        userAgent: 'my.app',
        client: MockClient((_) async {
          times.add(DateTime.now());
          return json({'error': 'x'});
        }),
      );
      await Future.wait([geocoder.reverse(point), geocoder.reverse(point)]);
      expect(
        times[1].difference(times[0]).inMilliseconds,
        greaterThanOrEqualTo(950),
      );
    });
  });

  group('MapTiler', () {
    test('puts longitude first and reads the areas around', () async {
      late Uri url;
      final geocoder = MapTilerGeocoder(
        apiKey: 'secret',
        client: MockClient((request) async {
          url = request.url;
          return json({
            'type': 'FeatureCollection',
            'features': [
              {
                'id': 'address.1',
                'text': 'Rue de Rivoli',
                'place_name': 'Rue de Rivoli, Paris, France',
                'properties': {'country_code': 'fr'},
                'context': [
                  {'id': 'postal_code.2', 'text': '75001'},
                  {'id': 'municipality.3', 'text': 'Paris'},
                  {'id': 'region.4', 'text': 'Ile-de-France'},
                  {'id': 'country.5', 'text': 'France'},
                ],
              },
            ],
          });
        }),
      );
      final place = (await geocoder.reverse(point))!;
      expect(url.path, '/geocoding/55.270000,25.200000.json');
      expect(url.queryParameters['key'], 'secret');
      expect(place.countryCode, 'FR');
      expect(place.stateNames, ['Ile-de-France']);
      expect(place.cityNames, ['Paris']);
      expect(place.postcode, '75001');
    });

    test('never shows the key in an error', () async {
      for (final client in [
        MockClient((_) async => json({}, 403)),
        MockClient(
          (request) async => throw http.ClientException('failed', request.url),
        ),
        MockClient((_) async => http.Response('<html>', 200)),
      ]) {
        final geocoder = MapTilerGeocoder(apiKey: 'secret', client: client);
        await expectLater(
          geocoder.reverse(point),
          throwsA(
            isA<CscGeocoderException>().having(
              (e) => '$e',
              'text',
              isNot(contains('secret')),
            ),
          ),
        );
      }
    });
  });
}

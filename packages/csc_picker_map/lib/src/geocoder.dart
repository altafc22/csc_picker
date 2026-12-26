import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'place.dart';

/// Finds the address of a point on the map.
///
/// Extend this to use another service.
abstract class CscGeocoder {
  /// Allows subclasses to be constant.
  const CscGeocoder();

  /// The address at [point], or null where there is none, such as at sea.
  ///
  /// Names should be in English whatever the user's language is, because that
  /// is how `csc_picker` knows them. Throws when the service fails.
  Future<CscPlace?> reverse(LatLng point);
}

/// Thrown when an address service does not answer as expected.
class CscGeocoderException implements Exception {
  /// Creates the exception.
  const CscGeocoderException(this.message, {this.statusCode});

  /// What went wrong. Never contains the API key.
  final String message;

  /// HTTP status, if there was a response.
  final int? statusCode;

  @override
  String toString() => 'CscGeocoderException: $message';
}

const _timeout = Duration(seconds: 15);

Future<Map<String, dynamic>> _getJson(
  Uri uri, {
  required String service,
  http.Client? client,
  Map<String, String>? headers,
}) async {
  final http.Response response;
  try {
    response = await (client?.get ?? http.get)(
      uri,
      headers: headers,
    ).timeout(_timeout);
  } on Exception catch (error) {
    // Client errors can quote the address, and with it the key.
    throw CscGeocoderException('$service: ${error.runtimeType}');
  }
  if (response.statusCode != 200) {
    throw CscGeocoderException(
      '$service answered with status ${response.statusCode}',
      statusCode: response.statusCode,
    );
  }
  try {
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  } on Object {
    throw CscGeocoderException('$service sent an unreadable answer');
  }
}

/// Uses Nominatim, the address service of OpenStreetMap.
///
/// The public server is meant for light use: at most one request per second
/// from all users of an app together. This class keeps one device to that, but
/// for an app with many users set [baseUrl] to a server of your own or of a
/// provider. See https://operations.osmfoundation.org/policies/nominatim/.
class NominatimGeocoder extends CscGeocoder {
  /// Creates the geocoder.
  NominatimGeocoder({
    required this.userAgent,
    this.baseUrl = 'https://nominatim.openstreetmap.org',
    this.client,
  });

  /// Identifies your app, as the service demands. For example
  /// `com.example.shop (contact@example.com)`. Browsers do not send it.
  final String userAgent;

  /// Address of the server, without `/reverse`.
  final String baseUrl;

  /// HTTP client to use. The caller closes it.
  final http.Client? client;

  static DateTime? _next;

  @override
  Future<CscPlace?> reverse(LatLng point) async {
    final now = DateTime.now();
    final start = _next != null && _next!.isAfter(now) ? _next! : now;
    _next = start.add(const Duration(seconds: 1));
    if (start.isAfter(now)) await Future<void>.delayed(start.difference(now));

    final json = await _getJson(
      Uri.parse('$baseUrl/reverse').replace(
        queryParameters: {
          'format': 'jsonv2',
          'lat': point.latitude.toStringAsFixed(6),
          'lon': point.longitude.toStringAsFixed(6),
          'accept-language': 'en',
        },
      ),
      service: 'Nominatim',
      client: client,
      headers: {'User-Agent': userAgent},
    );
    return parse(json);
  }

  /// Reads an answer of the service.
  @visibleForTesting
  static CscPlace? parse(Map<String, dynamic> json) {
    final address = json['address'];
    if (address is! Map) return null;
    final country = address['country_code'];
    if (country is! String) return null;

    List<String> values(List<String> keys) => [
      for (final key in keys)
        if (address[key] case final String value) value,
    ];
    final codes = [
      for (final key in address.keys)
        if (key is String && key.startsWith('ISO3166-2-lvl')) key,
    ]..sort((a, b) => _level(a).compareTo(_level(b)));
    final street = values(['house_number', 'road']).join(' ');
    return CscPlace(
      countryCode: country.toUpperCase(),
      stateCodes: values(codes),
      stateNames: values([
        'state',
        'region',
        'province',
        'state_district',
        'county',
      ]),
      cityNames: values(['city', 'town', 'village', 'municipality', 'hamlet']),
      otherNames: values([
        'city_district',
        'borough',
        'suburb',
        'county',
        'state_district',
        'state',
      ]),
      address: json['display_name'] as String? ?? '',
      street: street.isEmpty ? null : street,
      postcode: address['postcode'] as String?,
    );
  }

  static int _level(String key) =>
      int.tryParse(key.substring('ISO3166-2-lvl'.length)) ?? 99;
}

/// Uses the geocoding service of MapTiler, which needs an API key.
///
/// Restrict the key to your app in the MapTiler account, because anyone can
/// read a key from a published app.
class MapTilerGeocoder extends CscGeocoder {
  /// Creates the geocoder.
  const MapTilerGeocoder({required this.apiKey, this.client});

  /// Your MapTiler key.
  final String apiKey;

  /// HTTP client to use. The caller closes it.
  final http.Client? client;

  @override
  Future<CscPlace?> reverse(LatLng point) async {
    final longitude = point.longitude.toStringAsFixed(6);
    final latitude = point.latitude.toStringAsFixed(6);
    final json = await _getJson(
      Uri.https('api.maptiler.com', '/geocoding/$longitude,$latitude.json', {
        'key': apiKey,
        'language': 'en',
      }),
      service: 'MapTiler',
      client: client,
    );
    return parse(json);
  }

  /// Reads an answer of the service.
  @visibleForTesting
  static CscPlace? parse(Map<String, dynamic> json) {
    final features = json['features'];
    if (features is! List || features.isEmpty) return null;
    final feature = features.first as Map<String, dynamic>;
    // The feature itself, and the areas around it.
    final parts = [
      feature,
      for (final part in feature['context'] as List? ?? const [])
        if (part is Map<String, dynamic>) part,
    ];
    String? country;
    final byType = <String, String>{};
    for (final part in parts) {
      final properties = part['properties'];
      final code =
          part['country_code'] ??
          (properties is Map ? properties['country_code'] : null);
      if (code is String && code.length == 2) country ??= code.toUpperCase();
      final type = '${part['id']}'.split('.').first;
      if (part['text'] case final String text) {
        byType.putIfAbsent(type, () => text);
      }
    }
    if (country == null) return null;
    List<String> values(List<String> types) => [
      for (final type in types) ?byType[type],
    ];
    return CscPlace(
      countryCode: country,
      stateNames: values(['region', 'subregion', 'county']),
      cityNames: values([
        'municipality',
        'joint_municipality',
        'place',
        'locality',
      ]),
      otherNames: values(['municipal_district', 'neighbourhood', 'county']),
      address: feature['place_name'] as String? ?? '',
      street: byType['address'] ?? byType['road'],
      postcode: byType['postal_code'],
    );
  }
}

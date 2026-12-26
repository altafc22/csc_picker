import 'package:flutter/foundation.dart';

/// The address of a point, as a [CscGeocoder] reports it.
///
/// Services differ in what they call a state or a city, so this holds every
/// candidate, the most likely one first.
@immutable
class CscPlace {
  /// Creates a place.
  const CscPlace({
    required this.countryCode,
    this.stateCodes = const [],
    this.stateNames = const [],
    this.cityNames = const [],
    this.otherNames = const [],
    this.address = '',
    this.street,
    this.postcode,
  });

  /// ISO 3166-1 alpha-2 code of the country.
  final String countryCode;

  /// ISO 3166-2 codes, from the largest division to the smallest.
  final List<String> stateCodes;

  /// Names of states, from the largest division to the smallest.
  final List<String> stateNames;

  /// Names of the city, town or village.
  final List<String> cityNames;

  /// Names of smaller or larger areas, such as a suburb or a county. They only
  /// count when they are in the city data.
  final List<String> otherNames;

  /// The whole address, for showing to the user.
  final String address;

  /// Street and house number.
  final String? street;

  /// Postal code.
  final String? postcode;

  @override
  String toString() => 'CscPlace($countryCode, $address)';
}

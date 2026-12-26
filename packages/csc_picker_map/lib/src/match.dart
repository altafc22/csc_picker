import 'package:csc_picker/csc_picker.dart';

import 'place.dart';

/// Territories that `csc_picker` lists as countries, while address services
/// report them as a part of one.
const _territories = {
  'CN-HK': 'HK',
  'CN-MO': 'MO',
  'CN-TW': 'TW',
  'FI-01': 'AX',
  'NL-AW': 'AW',
  'NL-CW': 'CW',
  'NL-SX': 'SX',
  'US-AS': 'AS',
  'US-GU': 'GU',
  'US-MP': 'MP',
  'US-PR': 'PR',
  'US-VI': 'VI',
};

/// Finds the country, state and city of [place] in the data of `csc_picker`.
///
/// Address services spell names in their own way, so states are matched by ISO
/// code before name, and cities allow for small differences. A city that is
/// not in the data is kept by the name the service gave.
///
/// Pass the [stateLevel] of the picker, to get a state that it lists. Returns
/// null if even the country is unknown.
Future<CscSelection?> matchCscPlace(
  CscPlace place, {
  CscRepository? repository,
  CscStateLevel stateLevel = CscStateLevel.automatic,
}) async {
  final data = repository ?? CscRepository.instance;
  var code = place.countryCode;
  for (final stateCode in place.stateCodes) {
    code = _territories[stateCode] ?? code;
  }
  final country = await data.findCountry(code);
  if (country == null) return null;
  final state = await _findState(place, country.iso2, data, stateLevel);
  if (state == null) return CscSelection(country: country);
  return CscSelection(
    country: country,
    state: state,
    city: await _findCity(place, state, data),
  );
}

Future<CscStateInfo?> _findState(
  CscPlace place,
  String iso2,
  CscRepository data,
  CscStateLevel level,
) async {
  final listed = (await data.states(iso2, level: level)).toSet();
  if (listed.isEmpty) return null;
  final queries = [
    ...place.stateCodes,
    ...place.stateNames.expand(_variants),
    // City states, and cities with the rank of a state.
    ...place.cityNames.expand(_variants),
    ...place.otherNames.expand(_variants),
  ];
  CscStateInfo? below;
  for (final query in queries) {
    final found = await data.findState(iso2, query);
    if (found == null) continue;
    if (listed.contains(found)) return found;
    // The picker lists regions, and this is a province.
    final parentId = found.parentId;
    if (parentId == null) continue;
    final parent = await data.stateById(iso2, parentId);
    if (parent != null && listed.contains(parent)) below ??= parent;
  }
  return below;
}

Future<CscCityInfo?> _findCity(
  CscPlace place,
  CscStateInfo state,
  CscRepository data,
) async {
  if (!state.hasCities) return null;
  for (final name in place.cityNames.expand(_variants)) {
    final city = await data.findCity(state, name);
    if (city != null) return city;
  }
  final cities = await data.cities(state);
  for (final name in place.cityNames.expand(_variants)) {
    CscCityInfo? closest;
    var best = 0.0;
    for (final city in cities) {
      final score = _similarity(_simple(name), _simple(city.name));
      if (score > best) (best, closest) = (score, city);
    }
    if (best >= 0.86) return closest;
  }
  for (final name in place.otherNames.expand(_variants)) {
    final city = await data.findCity(state, name);
    if (city != null) return city;
  }
  final name = place.cityNames.firstOrNull;
  return name == null
      ? null
      : CscCityInfo(
          name: name,
          countryCode: state.countryCode,
          stateId: state.id,
        );
}

final _prefix = RegExp(
  '^(city|town|municipality|state|province|region|emirate|governorate|'
  r'county|district|metropolitan city|comune|commune) of |^county ',
  caseSensitive: false,
);
final _suffix = RegExp(
  ' (city|town|municipality|state|province|region|emirate|governorate|'
  r'county|district|division|prefecture|oblast|metropolitan city)$',
  caseSensitive: false,
);

/// The name as it is, and without words like "City of".
Set<String> _variants(String name) {
  final short = name.replaceFirst(_prefix, '').replaceFirst(_suffix, '').trim();
  return {name, if (short.isNotEmpty) short, '$short City'};
}

final _doubled = RegExp(r'(.)\1');

/// Doubled letters differ a lot between ways to write the same name.
String _simple(String name) =>
    name.toLowerCase().replaceAllMapped(_doubled, (match) => match[1]!);

/// How alike two names are, from 0 to 1, by the letters that have to change.
double _similarity(String a, String b) {
  final longest = a.length > b.length ? a.length : b.length;
  if (longest < 5 || (a.length - b.length).abs() > 2) return 0;
  var previous = List.generate(b.length + 1, (i) => i);
  for (var i = 0; i < a.length; i++) {
    final row = [i + 1];
    for (var j = 0; j < b.length; j++) {
      final replace = previous[j] + (a[i] == b[j] ? 0 : 1);
      final remove = previous[j + 1] + 1;
      final insert = row[j] + 1;
      final least = replace < remove ? replace : remove;
      row.add(least < insert ? least : insert);
    }
    previous = row;
  }
  return 1 - previous.last / longest;
}

// Regenerates `assets/data/` from the Countries States Cities Database.
//
//   git clone --depth 1 https://github.com/dr5hn/countries-states-cities-database /tmp/csc
//   dart run tool/build_data.dart /tmp/csc
//
// Output:
//   assets/data/countries.json  every country, without its states
//   assets/data/<ISO2>.json     states and cities of one country
//
// Splitting by country means the picker only ever parses the country in use.
import 'dart:convert';
import 'dart:io';

/// Records that are not places people live in today.
const _skippedCityTypes = {
  'abandoned',
  'destroyed',
  'historical',
  'historical_capital',
  'religious',
};

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/build_data.dart <database checkout>');
    exit(64);
  }
  final source = '${args.single}/contributions';
  final legacy = _read('tool/legacy_names.json') as Map<String, dynamic>;
  final legacyCountries = legacy['countries'] as Map<String, dynamic>;
  final legacyStates = legacy['states'] as Map<String, dynamic>;

  // Real places that the database does not list, by country and state id.
  final restored = _read('tool/restored_cities.json') as Map<String, dynamic>;

  // Places that the database lists in the wrong state, by country and state id.
  final misplaced = _read('tool/misplaced_cities.json') as Map<String, dynamic>;

  final countries = _rows('$source/countries/countries.json');
  final states = _rows('$source/states/states.json');
  final output = Directory('assets/data');
  if (output.existsSync()) output.deleteSync(recursive: true);
  output.createSync(recursive: true);

  final statesByCountry = <String, List<Map<String, dynamic>>>{};
  for (final state in states) {
    // Indonesian island groups, which only group the real provinces.
    if (state['type'] == 'geographical unit') continue;
    statesByCountry
        .putIfAbsent(state['country_code'] as String, () => [])
        .add(state);
  }

  var stateTotal = 0;
  var cityTotal = 0;
  final countryRows = <Map<String, Object?>>[];
  for (final country in countries) {
    final iso2 = country['iso2'] as String;
    final name = country['name'] as String;
    final own = statesByCountry[iso2] ?? const [];
    final cities = <int, List<String>>{};
    final cityFile = File('$source/cities/$iso2.json');
    if (cityFile.existsSync()) {
      for (final city in _rows(cityFile.path)) {
        if (_skippedCityTypes.contains(city['type'])) continue;
        final stateId = city['state_id'] as int?;
        if (stateId == null) continue;
        cities.putIfAbsent(stateId, () => []).add(city['name'] as String);
      }
    }

    for (final MapEntry(:key, :value)
        in ((misplaced[iso2] as Map<String, dynamic>?) ?? const {}).entries) {
      cities[int.parse(key)]?.removeWhere((value as List).contains);
    }
    for (final MapEntry(:key, :value)
        in ((restored[iso2] as Map<String, dynamic>?) ?? const {}).entries) {
      cities
          .putIfAbsent(int.parse(key), () => [])
          .addAll((value as List).cast<String>());
    }

    final names = _uniqueNames(own);
    final stateRows = <Map<String, Object?>>[];
    for (final state in own) {
      final id = state['id'] as int;
      final list = {...?cities[id]}.toList()..sort();
      stateTotal++;
      cityTotal += list.length;
      final old = legacyStates['$id'] as String?;
      stateRows.add(
        _compact({
          'id': id,
          'name': names[id],
          'code': state['iso3166_2'],
          'type': state['type'],
          'parent': state['parent_id'],
          'native': _unless(state['native'], names[id]),
          'alias': _unless(old, names[id]),
          'tr': _translations(state['translations'], names[id]!),
          'cities': list.isEmpty ? null : list,
        }),
      );
    }
    stateRows.sort((a, b) => (a['id']! as int).compareTo(b['id']! as int));
    if (stateRows.isNotEmpty) {
      _write('${output.path}/$iso2.json', stateRows);
    }

    countryRows.add(
      _compact({
        'id': country['id'],
        'name': name,
        'iso2': iso2,
        'iso3': country['iso3'],
        'phone': country['phonecode'],
        'currency': country['currency'],
        'symbol': country['currency_symbol'],
        'capital': country['capital'],
        'native': _unless(country['native'], name),
        'alias': _unless(legacyCountries['${country['id']}'], name),
        'states': stateRows.isEmpty ? null : true,
        'tr': _translations(country['translations'], name),
      }),
    );
  }
  countryRows.sort(
    (a, b) => (a['name']! as String).compareTo(b['name']! as String),
  );
  _write('${output.path}/countries.json', countryRows);
  stdout.writeln(
    '${countryRows.length} countries, $stateTotal states, '
    '$cityTotal cities',
  );
}

/// Two states at the same level can share a name (Minsk city and Minsk
/// region), so repeated names get their type, or else their code, appended.
Map<int, String> _uniqueNames(List<Map<String, dynamic>> states) {
  final byId = {for (final s in states) s['id'] as int: s};
  String key(int id, String name) => '${byId[id]!['parent_id']}/$name';
  var names = {
    for (final s in states) s['id'] as int: (s['name'] as String).trim(),
  };
  final suffixes = <String? Function(Map<String, dynamic>)>[
    (s) => s['type'] as String?,
    (s) => (s['iso3166_2'] ?? s['id']).toString(),
  ];
  for (final suffix in suffixes) {
    final counts = <String, int>{};
    names.forEach((id, name) {
      counts.update(key(id, name), (n) => n + 1, ifAbsent: () => 1);
    });
    names = names.map((id, name) {
      final extra = counts[key(id, name)]! > 1 ? suffix(byId[id]!) : null;
      return MapEntry(id, extra == null ? name : '$name ($extra)');
    });
  }
  return names;
}

Map<String, String>? _translations(Object? value, String name) {
  if (value is! Map) return null;
  final result = {
    for (final entry in value.entries)
      if (entry.value is String &&
          (entry.value as String).trim().isNotEmpty &&
          entry.value != name)
        entry.key as String: (entry.value as String).trim(),
  };
  // Looking up pt-BR falls back to pt.
  if (result['pt-BR'] == result['pt']) result.remove('pt-BR');
  return result.isEmpty ? null : result;
}

Object? _unless(Object? value, Object? same) => value == same ? null : value;

Map<String, Object?> _compact(Map<String, Object?> row) =>
    row..removeWhere((_, value) => value == null || value == '');

Object? _read(String path) => jsonDecode(File(path).readAsStringSync());

List<Map<String, dynamic>> _rows(String path) =>
    (_read(path)! as List).cast<Map<String, dynamic>>();

void _write(String path, Object value) =>
    File(path).writeAsStringSync(jsonEncode(value));

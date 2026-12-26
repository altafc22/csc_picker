import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'csc_country.dart';
import 'fold.dart';
import 'models.dart';
import 'options.dart';

/// Offline access to the countries, states and cities behind the picker.
///
/// Data is read on first use and kept in memory: a small list of countries,
/// plus one file for each country whose states or cities are requested.
class CscRepository {
  /// Creates a repository that reads from [bundle], by default [rootBundle].
  CscRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  /// The repository that pickers use unless given another.
  static final CscRepository instance = CscRepository();

  /// Countries whose everyday division is the second level, not the first.
  static const _detailedByDefault = {
    'BE', 'DO', 'GQ', 'GW', 'IE', 'KN', 'MH', 'PH', 'TN', //
  };

  static const _root = 'packages/csc_picker/assets/data';

  final AssetBundle _bundle;

  // Results are cached rather than futures. A future stays tied to the zone it
  // was made in, so one from a finished widget test would never complete in
  // the next test.
  List<CscCountryInfo>? _countries;
  final Map<String, _CountryData> _data = {};

  /// Reads one of the data files: `countries`, or an ISO alpha-2 code for the
  /// states and cities of that country.
  ///
  /// Override this to correct the data, or to add places or languages.
  @protected
  Future<List<Map<String, dynamic>>> loadRows(String file) async {
    // Not loadString: that decodes large files in an isolate, which costs more
    // than it saves here and never completes under a fake test clock.
    final bytes = await _bundle.load('$_root/$file.json');
    final text = utf8.decode(Uint8List.sublistView(bytes));
    return (jsonDecode(text) as List).cast<Map<String, dynamic>>();
  }

  /// All countries, sorted by English name.
  Future<List<CscCountryInfo>> countries() async =>
      _countries ??= List.unmodifiable(
        (await loadRows('countries')).map(CscCountryInfo.fromJson),
      );

  Future<_CountryData> _dataOf(String iso2) async {
    if (_data[iso2] case final loaded?) return loaded;
    final country = await findCountry(iso2);
    if (country == null || !country.hasStates) return _CountryData.empty;
    final rows = await loadRows(iso2);
    return _data[iso2] ??= _CountryData(iso2, rows);
  }

  /// The states of the country with ISO alpha-2 code [iso2], sorted by name.
  Future<List<CscStateInfo>> states(
    String iso2, {
    CscStateLevel level = CscStateLevel.automatic,
  }) async {
    final code = iso2.toUpperCase();
    final data = await _dataOf(code);
    final detailed = switch (level) {
      CscStateLevel.automatic => _detailedByDefault.contains(code),
      CscStateLevel.top => false,
      CscStateLevel.detailed => true,
    };
    return _sorted(
      data.states.where((state) {
        if (!detailed) return state.parentId == null;
        // A region that is divided is listed only for cities of its own.
        return !data.children.containsKey(state.id) ||
            data.cities.containsKey(state.id);
      }),
      (state) => state.name,
    );
  }

  /// The cities of [state] and of its subdivisions, sorted by name.
  Future<List<CscCityInfo>> cities(CscStateInfo state) async {
    final data = await _dataOf(state.countryCode.toUpperCase());
    final seen = <String>{};
    return _sorted([
      for (final id in [state.id, ...?data.children[state.id]])
        for (final city in data.cities[id] ?? const <CscCityInfo>[])
          if (seen.add(city.name)) city,
    ], (city) => city.name);
  }

  /// Every city of the country with ISO alpha-2 code [iso2], sorted by name.
  ///
  /// Names repeat when several states have a city called the same.
  Future<List<CscCityInfo>> citiesOfCountry(String iso2) async {
    final data = await _dataOf(iso2.toUpperCase());
    return _sorted(data.cities.values.expand((c) => c), (city) => city.name);
  }

  /// Finds a country from its ISO alpha-2 or alpha-3 code or its name.
  ///
  /// Names match in English, in any bundled language, as spelled before
  /// version 1.0, and with or without a leading flag.
  Future<CscCountryInfo?> findCountry(String query) async {
    final all = await countries();
    final text = _withoutFlag(query);
    final code = text.toUpperCase();
    for (final country in all) {
      if (country.iso2 == code || country.iso3 == code) return country;
    }
    for (final country in all) {
      if (matchesName(text, country.name, [country.legacyName])) return country;
    }
    for (final country in all) {
      if (matchesName(
        text,
        country.nativeName ?? '',
        country.translations.values,
      )) {
        return country;
      }
    }
    return null;
  }

  /// Finds the country for a [constant].
  Future<CscCountryInfo?> countryOf(CscCountry constant) =>
      findCountry(constant.iso2);

  /// Finds a state of the country [iso2] from its name or ISO 3166-2 code.
  ///
  /// This looks at every level, so it also finds states that the picker does
  /// not list for this country.
  Future<CscStateInfo?> findState(String iso2, String query) async {
    final data = await _dataOf(iso2.toUpperCase());
    // Top level first: a region and a province can share a name.
    final all = [
      ...data.states.where((s) => s.parentId == null),
      ...data.states.where((s) => s.parentId != null),
    ];
    final code = query.trim().toUpperCase();
    for (final state in all) {
      if (state.code.isNotEmpty && state.code == code) return state;
    }
    for (final state in all) {
      if (matchesName(query, state.name, const [])) return state;
    }
    for (final state in all) {
      if (matchesName(query, state.legacyName ?? '', [
        state.nativeName,
        ...state.translations.values,
      ])) {
        return state;
      }
    }
    final bare = foldWithoutArticle(query);
    return bare == null ? null : findState(iso2, bare);
  }

  /// Finds a state by its [id].
  Future<CscStateInfo?> stateById(String iso2, int id) async {
    final data = await _dataOf(iso2.toUpperCase());
    return data.byId[id];
  }

  /// Finds a city of [state] by name.
  Future<CscCityInfo?> findCity(CscStateInfo state, String query) async {
    for (final city in await cities(state)) {
      if (matchesName(query, city.name, const [])) return city;
    }
    return null;
  }

  /// Forgets everything loaded so far, to free the memory.
  void clearCache() {
    _countries = null;
    _data.clear();
  }

  static String _withoutFlag(String text) => String.fromCharCodes(
    text.runes.where((rune) => rune < 0x1F1E6 || rune > 0x1F1FF),
  ).trim();

  static List<T> _sorted<T>(Iterable<T> items, String Function(T) name) {
    final keyed = [for (final item in items) (foldText(name(item)), item)]
      ..sort((a, b) => a.$1.compareTo(b.$1));
    return List.unmodifiable([for (final entry in keyed) entry.$2]);
  }
}

class _CountryData {
  _CountryData._(this.states, this.cities);

  factory _CountryData(String iso2, List<Map<String, dynamic>> rows) {
    final cities = <int, List<CscCityInfo>>{};
    final parentsWithCities = <int>{};
    for (final row in rows) {
      final names = (row['cities'] as List?)?.cast<String>();
      if (names == null) continue;
      final id = row['id'] as int;
      if (row['parent'] case final int parent) parentsWithCities.add(parent);
      cities[id] = [
        for (final name in names)
          CscCityInfo(name: name, stateId: id, countryCode: iso2),
      ];
    }
    return _CountryData._([
      for (final row in rows)
        CscStateInfo(
          id: row['id'] as int,
          name: row['name'] as String,
          countryCode: iso2,
          code: row['code'] as String? ?? '',
          type: row['type'] as String? ?? '',
          parentId: row['parent'] as int?,
          nativeName: row['native'] as String?,
          legacyName: row['alias'] as String?,
          translations: (row['tr'] as Map?)?.cast<String, String>() ?? const {},
          hasCities:
              cities.containsKey(row['id']) ||
              parentsWithCities.contains(row['id']),
        ),
    ], cities);
  }

  static final _CountryData empty = _CountryData._(const [], const {});

  final List<CscStateInfo> states;

  /// Cities by the id of the state they are recorded under.
  final Map<int, List<CscCityInfo>> cities;

  late final Map<int, CscStateInfo> byId = {for (final s in states) s.id!: s};

  late final Map<int, List<int>> children = () {
    final result = <int, List<int>>{};
    for (final state in states) {
      if (state.parentId case final int parent) {
        result.putIfAbsent(parent, () => []).add(state.id!);
      }
    }
    return result;
  }();
}

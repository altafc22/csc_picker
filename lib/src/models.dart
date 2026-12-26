import 'package:flutter/widgets.dart';

import 'csc_country.dart';
import 'fold.dart';

String _localized(String name, Map<String, String> names, Locale? locale) {
  if (locale == null) return name;
  final country = locale.countryCode;
  return (country == null ? null : names['${locale.languageCode}-$country']) ??
      names[locale.languageCode] ??
      (locale.languageCode == 'zh' ? names['zh-CN'] : null) ??
      name;
}

/// A country and its reference data.
@immutable
class CscCountryInfo {
  /// Creates a country.
  const CscCountryInfo({
    required this.name,
    required this.iso2,
    this.id,
    this.iso3 = '',
    this.phoneCode = '',
    this.currency = '',
    this.currencySymbol = '',
    this.capital = '',
    this.nativeName,
    this.hasStates = false,
    this.translations = const {},
    this.legacyName,
  });

  /// Reads a row of the bundled data.
  factory CscCountryInfo.fromJson(Map<String, dynamic> json) => CscCountryInfo(
    id: json['id'] as int?,
    name: json['name'] as String,
    iso2: json['iso2'] as String,
    iso3: json['iso3'] as String? ?? '',
    phoneCode: json['phone'] as String? ?? '',
    currency: json['currency'] as String? ?? '',
    currencySymbol: json['symbol'] as String? ?? '',
    capital: json['capital'] as String? ?? '',
    nativeName: json['native'] as String?,
    hasStates: json['states'] == true,
    translations: (json['tr'] as Map?)?.cast<String, String>() ?? const {},
    legacyName: json['alias'] as String?,
  );

  /// Identifier in the source database.
  final int? id;

  /// English name.
  final String name;

  /// ISO 3166-1 alpha-2 code, for example `AE`.
  final String iso2;

  /// ISO 3166-1 alpha-3 code, for example `ARE`.
  final String iso3;

  /// International dialing code without the plus sign, for example `971`.
  final String phoneCode;

  /// ISO 4217 currency code, for example `AED`.
  final String currency;

  /// Currency symbol.
  final String currencySymbol;

  /// English name of the capital.
  final String capital;

  /// Name in the country's own language, when it differs from [name].
  final String? nativeName;

  /// Whether there are states to choose from. Small territories have none.
  final bool hasStates;

  /// Names by language code.
  final Map<String, String> translations;

  /// Name used by versions of this package before 1.0, when different.
  final String? legacyName;

  /// Flag emoji. Windows shows two letters instead: see `CscCountryFlag`.
  String get flag => String.fromCharCodes([
    for (final unit in iso2.toUpperCase().codeUnits) unit + 0x1F1E6 - 0x41,
  ]);

  /// The matching constant.
  CscCountry? get constant => CscCountry.fromIso2(iso2);

  /// Name in the language of [locale], or [name] if there is none.
  String localizedName(Locale? locale) =>
      _localized(name, translations, locale);

  @override
  bool operator ==(Object other) =>
      other is CscCountryInfo && other.iso2 == iso2 && other.name == name;

  @override
  int get hashCode => Object.hash(iso2, name);

  @override
  String toString() => name;
}

/// A state, province, region or other division of a country.
@immutable
class CscStateInfo {
  /// Creates a state.
  const CscStateInfo({
    required this.name,
    required this.countryCode,
    this.id,
    this.code = '',
    this.type = '',
    this.parentId,
    this.nativeName,
    this.hasCities = false,
    this.translations = const {},
    this.legacyName,
  });

  /// Identifier in the source database. Null for a value that was set by the
  /// app and is not in the data.
  final int? id;

  /// English name.
  final String name;

  /// ISO 3166-1 alpha-2 code of the country.
  final String countryCode;

  /// ISO 3166-2 code, for example `AE-DU`. Empty when there is none.
  final String code;

  /// Kind of division in lower case, for example `emirate` or `province`.
  final String type;

  /// The [id] of the division this one belongs to, if any.
  final int? parentId;

  /// Name in the local language, when it differs from [name].
  final String? nativeName;

  /// Whether there are cities to choose from.
  final bool hasCities;

  /// Names by language code.
  final Map<String, String> translations;

  /// Name used by versions of this package before 1.0, when different.
  final String? legacyName;

  /// Name in the language of [locale], or [name] if there is none.
  String localizedName(Locale? locale) =>
      _localized(name, translations, locale);

  @override
  bool operator ==(Object other) =>
      other is CscStateInfo &&
      other.id == id &&
      other.name == name &&
      other.countryCode == countryCode;

  @override
  int get hashCode => Object.hash(id, name, countryCode);

  @override
  String toString() => name;
}

/// A city, town or other settlement.
@immutable
class CscCityInfo {
  /// Creates a city.
  const CscCityInfo({
    required this.name,
    required this.countryCode,
    this.stateId,
  });

  /// Name of the city.
  final String name;

  /// ISO 3166-1 alpha-2 code of the country.
  final String countryCode;

  /// The [CscStateInfo.id] of the division the city is recorded under.
  final int? stateId;

  @override
  bool operator ==(Object other) =>
      other is CscCityInfo &&
      other.name == name &&
      other.stateId == stateId &&
      other.countryCode == countryCode;

  @override
  int get hashCode => Object.hash(name, stateId, countryCode);

  @override
  String toString() => name;
}

/// What is currently selected in the picker.
@immutable
class CscSelection {
  /// Creates a selection.
  const CscSelection({this.country, this.state, this.city});

  /// Nothing selected.
  static const CscSelection empty = CscSelection();

  /// The selected country.
  final CscCountryInfo? country;

  /// The selected state.
  final CscStateInfo? state;

  /// The selected city.
  final CscCityInfo? city;

  /// Whether nothing is selected.
  bool get isEmpty => country == null && state == null && city == null;

  /// Whether everything that can be selected has been. A country without
  /// states, or a state without cities, needs nothing further.
  bool get isComplete {
    final country = this.country;
    final state = this.state;
    if (country == null) return false;
    if (!country.hasStates) return true;
    if (city != null) return true;
    return state != null && !state.hasCities;
  }

  /// The selected names from the most to the least specific, such as
  /// `Al Ain, Abu Dhabi, United Arab Emirates`.
  String format({String separator = ', ', Locale? locale}) => [
    ?city?.name,
    ?state?.localizedName(locale),
    ?country?.localizedName(locale),
  ].join(separator);

  /// Plain values, for storing or sending the selection.
  Map<String, Object?> toJson() => {
    'country': country?.name,
    'countryCode': country?.iso2,
    'state': state?.name,
    'stateCode': state?.code,
    'city': city?.name,
  };

  @override
  bool operator ==(Object other) =>
      other is CscSelection &&
      other.country == country &&
      other.state == state &&
      other.city == city;

  @override
  int get hashCode => Object.hash(country, state, city);

  @override
  String toString() => 'CscSelection(${format()})';
}

/// Whether [query] names something called [name], or any of [others].
bool matchesName(String query, String name, Iterable<String?> others) {
  final folded = foldText(query);
  if (folded.isEmpty) return false;
  return foldText(name) == folded ||
      others.any((other) => other != null && foldText(other) == folded);
}

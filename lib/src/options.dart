// ignore_for_file: constant_identifier_names

/// How the country, state and city fields are arranged.
enum Layout {
  /// One field below the other.
  vertical,

  /// Country and state share a row, with city below them.
  horizontal,
}

/// Where country flags are shown.
enum CountryFlag {
  /// In the list of countries, but not in the field after selecting one.
  SHOW_IN_DROP_DOWN_ONLY,

  /// In the list of countries and in the field.
  ENABLE,

  /// Nowhere.
  DISABLE,
}

/// How the list of choices opens.
enum CscPickerMode {
  /// A centered dialog.
  dialog,

  /// A sheet that slides up from the bottom, which suits phones.
  bottomSheet,
}

/// Which administrative level the state field lists.
///
/// Some countries have two: Italy has regions divided into provinces.
enum CscStateLevel {
  /// The level people normally use in an address, chosen per country.
  ///
  /// This is the top level, except in a few countries (such as Ireland and
  /// the Philippines) where counties or provinces are the everyday unit.
  automatic,

  /// Only the top level. Each entry includes the cities of its subdivisions.
  top,

  /// The most detailed level available.
  detailed,
}

/// One of the three fields of the picker.
enum CscField {
  /// The country field.
  country,

  /// The state, province or region field.
  state,

  /// The city field.
  city,
}

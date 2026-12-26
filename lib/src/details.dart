import 'package:flutter/widgets.dart';

import 'models.dart';
import 'options.dart';

/// Builds one of the fields of the picker.
typedef CscFieldBuilder =
    Widget Function(BuildContext context, CscFieldDetails details);

/// Builds one row in the list of choices.
///
/// The row handles taps itself, so the result only has to draw the item.
typedef CscItemBuilder = Widget Function(BuildContext context, CscItem item);

/// Draws the flag of a country, in the field and in the list.
typedef CscFlagBuilder =
    Widget Function(BuildContext context, CscCountryInfo country);

/// Arranges the fields of the picker.
typedef CscLayoutBuilder =
    Widget Function(BuildContext context, CscFields fields);

/// The fields of the picker, ready to be placed by a [CscLayoutBuilder].
///
/// Use each one at most once. A field that is left out, or turned off, takes
/// no space.
@immutable
class CscFields {
  /// Creates the set of fields.
  const CscFields({
    required this.country,
    required this.state,
    required this.city,
  });

  /// The country field.
  final Widget country;

  /// The state field.
  final Widget state;

  /// The city field.
  final Widget city;
}

/// What a [CscFieldBuilder] needs to draw a field.
@immutable
class CscFieldDetails {
  /// Creates field details.
  const CscFieldDetails({
    required this.field,
    required this.label,
    this.text,
    this.flag,
    this.country,
    this.open,
    this.clear,
  });

  /// Which field this is.
  final CscField field;

  /// The field's label.
  final String label;

  /// The selected name, or null when nothing is selected.
  final String? text;

  /// The flag to show as an emoji, or null when there is none or flags are
  /// turned off. Windows shows two letters instead: see `CscCountryFlag`.
  final String? flag;

  /// The selected country, if this is the country field.
  final CscCountryInfo? country;

  /// Opens the list of choices. Null when the field is disabled.
  final VoidCallback? open;

  /// Clears the field. Null when it is empty, disabled, or when clearing is
  /// turned off.
  final VoidCallback? clear;

  /// Whether the field can be opened.
  bool get isEnabled => open != null;
}

/// One choice in the list.
@immutable
class CscItem {
  /// Creates an item.
  const CscItem({
    required this.field,
    required this.value,
    required this.title,
    this.subtitle,
    this.flag,
    this.searchTerms = const [],
    this.codes = const [],
    this.isSelected = false,
  });

  /// The field this choice is for.
  final CscField field;

  /// The `CscCountryInfo`, `CscStateInfo` or `CscCityInfo` behind the row.
  final Object value;

  /// The name to show.
  final String title;

  /// A second line that tells apart items with the same name.
  final String? subtitle;

  /// The flag to show as an emoji, if any. For a picture, see
  /// `CscCountryFlag`.
  final String? flag;

  /// Other names that a search should match.
  final List<String> searchTerms;

  /// Codes that a search matches only in full, such as `AE` or `+971`.
  final List<String> codes;

  /// Whether this is the current selection.
  final bool isSelected;
}

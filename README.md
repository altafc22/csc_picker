# csc_picker: country, state and city picker for Flutter

[![pub package](https://img.shields.io/pub/v/csc_picker.svg)](https://pub.dev/packages/csc_picker)
[![pub points](https://img.shields.io/pub/points/csc_picker)](https://pub.dev/packages/csc_picker/score)
[![likes](https://img.shields.io/pub/likes/csc_picker)](https://pub.dev/packages/csc_picker)
[![CI](https://github.com/altafc22/csc_picker/actions/workflows/ci.yml/badge.svg)](https://github.com/altafc22/csc_picker/actions/workflows/ci.yml)

Three dependent (cascading) dropdown fields for choosing a country, then its
states, then its cities. Made for address, sign-up and checkout forms. It works offline, with
250 countries, 5,300 states and provinces, and 165,000 cities.

| Fields | Search | Bottom sheet |
| :-: | :-: | :-: |
| <img src="https://raw.githubusercontent.com/altafc22/csc_picker/master/screenshot/form.png" width="220" alt="Fields with the United Arab Emirates, Abu Dhabi and Ghayathi selected"> | <img src="https://raw.githubusercontent.com/altafc22/csc_picker/master/screenshot/search.png" width="220" alt="Dialog listing the countries that match united"> | <img src="https://raw.githubusercontent.com/altafc22/csc_picker/master/screenshot/bottom_sheet.png" width="220" alt="List of cities in a bottom sheet"> |

| Your own layout | Dark mode and localized names | Form validation |
| :-: | :-: | :-: |
| <img src="https://raw.githubusercontent.com/altafc22/csc_picker/master/screenshot/custom_form.png" width="220" alt="Country, state and city placed between the name, street and ZIP fields of an address form"> | <img src="https://raw.githubusercontent.com/altafc22/csc_picker/master/screenshot/dark_localized.png" width="220" alt="Countries in Arabic on a dark background"> | <img src="https://raw.githubusercontent.com/altafc22/csc_picker/master/screenshot/validation.png" width="220" alt="Error below the empty fields of a form"> |

- Search that ignores accents and understands ISO and dial codes
- Validation, saving and resetting inside a `Form`
- A controller to read, set and clear the selection
- Country flags on every platform, ISO country codes, phone codes and currencies
- Country and state names in 19 languages
- Place the fields anywhere in your form, with the look of your own inputs
- Light and dark themes
- All platforms: Android, iOS, web, macOS, Windows and Linux

## Getting started

```sh
flutter pub add csc_picker
```

```dart
import 'package:csc_picker/csc_picker.dart';

CSCPicker(
  onChanged: (selection) {
    print(selection.country?.iso2); // AE
    print(selection.state?.name); // Abu Dhabi
    print(selection.city?.name); // Ghayathi
  },
)
```

Requires Flutter 3.44 or later. Upgrading from 0.2? See [Migrating](#migrating-from-02).

## In a form

```dart
Form(
  key: formKey,
  child: CSCPicker(
    validator: CSCPicker.required(message: 'Please complete your address'),
    onSaved: (selection) => address = selection!,
  ),
)
```

`CSCPicker.required` only asks for what exists: a country without states is
complete by itself.

## Controlling the selection

```dart
final controller = CscPickerController();

CSCPicker(controller: controller);

await controller.select(country: 'AE', state: 'Abu Dhabi', city: 'Ghayathi');
controller.value.format(); // Ghayathi, Abu Dhabi, United Arab Emirates
controller.clear();
```

`select` takes names or ISO codes. To store a selection, `value.toJson()` gives
you both.

To only set a starting point, use `defaultCountry`, or `currentCountry`,
`currentState` and `currentCity`.

## Choosing which countries to list

```dart
CSCPicker(
  favoriteCountries: const [CscCountry.United_Arab_Emirates], // repeated on top
  excludeCountries: const [CscCountry.Antarctica],
  // or list only a few:
  // countryFilter: const [CscCountry.India, CscCountry.Nepal],
)
```

## Regions and provinces

Some countries have two levels: Italy has regions divided into provinces. The
state field shows the level people normally use, and never mixes the two. Set
`stateLevel` to `CscStateLevel.top` or `CscStateLevel.detailed` to decide
yourself.

## Languages

```dart
CSCPicker(
  nameLocale: Localizations.localeOf(context),
  countryDropdownLabel: 'Pays',
  countrySearchPlaceholder: 'Rechercher un pays',
)
```

This translates the names of countries and states, not cities. Callbacks report
English names whatever the language, so stored values stay the same.

## Arranging the fields

`layout` puts the fields below each other or side by side. For any other
arrangement use `layoutBuilder`, which hands you the fields to place where you
like, also with other inputs in between:

```dart
CSCPicker(
  layoutBuilder: (context, fields) => Column(
    spacing: 14,
    children: [
      fields.country,
      TextFormField(),
      Row(
        spacing: 14,
        children: [
          Expanded(child: fields.state),
          Expanded(child: fields.city),
        ],
      ),
    ],
  ),
)
```

A validation error appears below the first field that needs attention. The
[example](example/lib/custom_form.dart) has a complete address form.

## Styling

The picker follows the theme of your app. To adjust it, use
`dropdownDecoration`, `disabledDropdownDecoration`, `selectedItemStyle`,
`dropdownLabelStyle`, `dropdownItemStyle`, `dropdownHeadingStyle`,
`dropdownIcon`, `selectedItemPadding`, `spacing`, `searchBarRadius` and
`dropdownDialogRadius`.

To match the text fields of your form, pass the same `InputDecoration`:

```dart
CSCPicker(
  inputDecoration: const InputDecoration(border: OutlineInputBorder()),
)
```

`inputDecorationBuilder` does the same with a decoration for each field, for
example to give them different icons.

For a different design, draw the parts yourself:

```dart
CSCPicker(
  fieldBuilder: (context, field) => ListTile(
    title: Text(field.label),
    subtitle: Text(field.text ?? 'Not selected'),
    enabled: field.isEnabled,
    onTap: field.open,
  ),
  itemBuilder: (context, item) => Padding(
    padding: const EdgeInsets.all(12),
    child: Text(item.title),
  ),
)
```

Flags are pictures that look the same on every platform. For another shape, or
for the emoji of the platform, use `flagBuilder`:

```dart
CSCPicker(
  flagBuilder: (context, country) => CscCountryFlag.circle(country.iso2),
)
```

`CscCountryFlag` also works in your own widgets, and in the builders above.

## Other options

| Option | Default | |
| --- | --- | --- |
| `layout` | `horizontal` | Country and state side by side, or `vertical` |
| `pickerMode` | `dialog` | Open the list in a dialog or a `bottomSheet` |
| `showCountry`, `showStates`, `showCities` | `true` | Hide a field. Without states, the city field lists the whole country |
| `fieldHeight` | at least 48 | Height of each field |
| `showClearButton` | `false` | Let the user clear a field |
| `flagState` | `ENABLE` | Show flags everywhere, only in the list, or not at all |
| `disableCountry` | `false` | Lock the country |
| `enabled` | `true` | Turn off the whole picker |
| `autofocusSearch` | `true` | Open the keyboard along with the list |

## Data without the widget

```dart
final countries = await CscRepository.instance.countries();
final states = await CscRepository.instance.states('AE');
final cities = await CscRepository.instance.cities(states.first);
```

### Your own data or languages

Override `loadRows` to change what the picker reads, for example to add a
language. The files in `assets/data/` show the format.

```dart
class MyRepository extends CscRepository {
  @override
  Future<List<Map<String, dynamic>>> loadRows(String file) async {
    final rows = await super.loadRows(file);
    if (file == 'countries') {
      final row = rows.firstWhere((row) => row['iso2'] == 'PK');
      (row['tr'] as Map)['ur'] = 'پاکستان';
    }
    return rows;
  }
}

CSCPicker(repository: MyRepository(), nameLocale: const Locale('ur'))
```

Keep one instance of it, rather than making a new one in every `build`.

## Common questions

**How do I use it as a country picker only?**

```dart
CSCPicker(showStates: false, showCities: false)
```

**How do I list the states or cities of one country?**

```dart
CSCPicker(
  defaultCountry: CscCountry.India,
  showCountry: false,
)
```

**How do I get the country code or phone code?**

```dart
CSCPicker(
  onChanged: (selection) {
    print(selection.country?.iso2); // IN
    print(selection.country?.phoneCode); // 91
    print(selection.country?.currency); // INR
  },
)
```

**How do I start from the country of the device?**

```dart
final code = PlatformDispatcher.instance.locale.countryCode;
CSCPicker(defaultCountry: code == null ? null : CscCountry.fromIso2(code));
```

**A city is missing. What can I do?**

[Add it from your app](#your-own-data-or-languages), and report it to the
[database](https://github.com/dr5hn/countries-states-cities-database) so that
everyone gets it.

**How do I add a phone number to the form?**

Use [csc_phone_field](https://pub.dev/packages/csc_phone_field), a phone number
field with a country code picker. It takes the same decoration as the other
fields, and can start with the country that was picked here:

```dart
CscPhoneField(initialCountry: selection.country?.iso2)
```

## Migrating from 0.2

Most code keeps working as it is. What to check:

- **Flutter 3.44 or later is required**, because the package now uses
  `material_ui`, the new home of the Material widgets.
- **If your app still imports `package:flutter/material.dart`**, the picker
  works and follows light and dark mode, but cannot see your theme colors.
  Pass them with `theme:`, using `ThemeData` from `package:material_ui`.
- **Many names changed**, such as "Korea South" to "South Korea" and "Sharjah
  Emirate" to "Sharjah". Stored old names are still understood by
  `currentCountry`, `currentState` and `controller.select`, but callbacks
  report the new ones. Compare ISO codes rather than names.
- **States no longer mix levels.** The United Kingdom, for example, now lists
  its four nations. Use `stateLevel: CscStateLevel.detailed` for the counties
  and boroughs.
- `onCountryChanged` reports an empty string when the country is cleared.
- `dropdown_with_search.dart` and `model/select_status_model.dart` are gone.
  Use `fieldBuilder` and `CscRepository` instead.

## Data

The data comes from the
[Countries States Cities Database](https://github.com/dr5hn/countries-states-cities-database)
under the Open Database License, which asks for attribution: see
[DATA_LICENSE.md](DATA_LICENSE.md). Please report missing or wrong places
there. To update the data in this package:

```sh
git clone --depth 1 https://github.com/dr5hn/countries-states-cities-database /tmp/csc
dart run tool/build_data.dart /tmp/csc
flutter test
```

## 1.1.0

* Flags are pictures now, so that they look the same on every platform. Windows
  showed two letters instead. The new `flagBuilder` draws them in another way,
  and `CscCountryFlag` shows them in your own widgets.
* `CscFieldDetails` has the selected `country`.
* The README shows how to add a phone number field, with `csc_phone_field`.
* The ripple of a row no longer shows behind the search box.

To keep the emoji:
`flagBuilder: (context, country) => Text(country.flag)`.

## 1.0.1

* Adds 131 missing cities, among them Antananarivo, Asunción, Shymkent, Konya,
  Trabzon, Rafah and El Shorouk.
* Moves cities of Toamasina, Madagascar, that were listed under Antsiranana.
* Search finds a place typed with an Arabic article in front that the list
  leaves out: "Al-Sharqia" finds Sharqia in Egypt. So does `findState`.
* Answers common questions in the README, and describes the package better.

## 1.0.0

Rewritten for current Flutter. See
[Migrating from 0.2](https://github.com/altafc22/csc_picker#migrating-from-02).

Breaking

* Requires Flutter 3.44 and uses `material_ui` instead of
  `package:flutter/material.dart`. Apps that have not migrated yet are
  supported too. See Flutter's guide to
  [using migrated dependencies in an unmigrated app](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui#using-migrated-dependencies-in-an-unmigrated-app).
* Many country and state names changed with the new data. Old names are still
  accepted as input.
* The state field no longer mixes regions with their provinces (#48, #71).
* Removed `dropdown_with_search.dart` and `model/select_status_model.dart`.

New

* `onChanged` reports the selection with ISO codes, dial code and currency (#25).
* `CscPickerController` sets and clears the selection (#21, #26, #37).
* `validator`, `onSaved` and `autovalidateMode` for use in a `Form` (#22).
* Follows the theme of the app, including dark mode (#33).
* `fieldBuilder` and `itemBuilder` for a custom design (#28, #32).
* `layoutBuilder` places the fields anywhere in your form (#28).
* `inputDecoration`, `inputDecorationBuilder` and `fieldHeight` to match other form fields (#28, #32).
* `showCountry` hides the country field (#28).
* `dropdownLabelStyle` (#90), `spacing` (#87) and `dropdownIcon` (#77).
* `nameLocale` shows countries and states in 19 languages (#35, #86).
* `pickerMode` opens the list in a bottom sheet.
* `favoriteCountries`, `excludeCountries`, `showClearButton`, `stateLevel`,
  `enabled` and `autofocusSearch`.
* Search ignores accents and matches ISO and dial codes (#73).
* `CscRepository` gives access to the data without the widget, and
  can be extended with your own data or languages (#35).
* Labels for screen readers.

Fixed

* Does not compile on current Flutter (#60, #92).
* Crash when a callback is not set (#52, #66).
* Crash with `defaultCountry` together with `countryFilter`.
* Hidden fields leave a gap in the vertical layout (#39, #50, #76).
* No cities when the state field is hidden (#65).
* Cities listed twice (#63).
* Placeholder labels reported as if they were values.
* `currentCountry`, `currentState` and `currentCity` are ignored after the
  first build.
* Missing and wrong places (#43, #53, #54, #69, #70).

Performance

* Loads one small file per country instead of parsing 7.8 MB of JSON on every
  selection, and searches large lists faster. The size of the package in a compressed app is about the same.

## [0.2.7] - 2021/05/14
    * Added filterCountry - you can select only those countries which you to display in dropdown

## [0.2.6] - 2021/05/14
    * Introduce the `currentCountry`, `currentState`, and `currentCity` properties to allow previously selected values to remain
    * Sort `CSCPicker` constructor first
    * Move `super.initState` before other calls in `csc_picker.dart`
    * Fix some typos, method names
    * Fix some async method types

## [0.2.4 - 0.2.5] - 2021/05/06
    * Now you can select default country in csc picker
    * Documentation updated
    
## [0.2.1 - 0.2.3] - 2021/04/05
    * dropdownDialogRadius option is added to change the dilogbox corner raduis
    * searchBarRadius option is added to change the searchbar corner raduis
    * selected item clear bug resolved
    * code optimized

## [0.2.0] - 2021/04/01
    * Added Dropdown Decoration options
    * Added Text Style options
    * Now support Null Safety
    
## [0.1.0] - 2021/03/24
    * Removed unwanter lines of code
    
## [0.0.9] - 2021/03/23
    * Removed showFlag parameter 
    * Added new parameter flagState to Enable (get flat with country name) / Disable (Disable flag) / ShowInDropdownOnly (display flag in dropdown only)
    * Performance Optimised
    * Minor bugs removed
    
## [0.0.6 - 0.0.8] - 2021/03/18
    * Added new feature to enable disable state and city dropdown
    * Supports Flutter Web
    * Performance Optimised
    * Minor bugs removed    
    
## [0.0.5] - 2021/03/10
    * Updated for flutter 2.0.1
    * Deprecated widgets removed.

## [0.0.4] - 2021/03/04
    * Code Formatted and optimised.
    * API Documentation Updated.
       
## [0.0.3] - 2021/03/02
    * Code Formatted and optimised.
    * Documentation Added.

## [0.0.2] - 2021/02/28
    * Search bug resolved.

## [0.0.1] - 2021/02/28
    * Initial Release.

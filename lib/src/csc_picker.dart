import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'choice_list.dart';
import 'controller.dart';
import 'csc_country.dart';
import 'details.dart';
import 'fold.dart';
import 'host_scope.dart';
import 'models.dart';
import 'options.dart';
import 'repository.dart';
import 'selector_field.dart';

/// Fields for choosing a country, then one of its states, then a city.
///
/// ```dart
/// CSCPicker(
///   onChanged: (selection) => print(selection.country?.iso2),
/// )
/// ```
///
/// Inside a [Form] it validates, saves and resets like any other form field.
class CSCPicker extends StatefulWidget {
  /// Creates a picker.
  const CSCPicker({
    super.key,
    this.controller,
    this.repository,
    this.onChanged,
    this.onCountryChanged,
    this.onStateChanged,
    this.onCityChanged,
    this.validator,
    this.onSaved,
    this.autovalidateMode,
    this.enabled = true,
    this.selectedItemStyle,
    this.dropdownLabelStyle,
    this.dropdownHeadingStyle,
    this.dropdownItemStyle,
    this.dropdownDecoration,
    this.disabledDropdownDecoration,
    this.dropdownIcon,
    this.inputDecoration,
    this.inputDecorationBuilder,
    this.fieldHeight,
    this.selectedItemPadding,
    this.searchBarRadius,
    this.dropdownDialogRadius,
    this.theme,
    this.spacing = 10,
    this.layoutBuilder,
    this.fieldBuilder,
    this.itemBuilder,
    this.flagBuilder,
    this.flagState = CountryFlag.ENABLE,
    this.layout = Layout.horizontal,
    this.pickerMode = CscPickerMode.dialog,
    this.stateLevel = CscStateLevel.automatic,
    this.nameLocale,
    this.showCountry = true,
    this.showStates = true,
    this.showCities = true,
    this.showClearButton = false,
    this.autofocusSearch = true,
    this.defaultCountry,
    this.currentCountry,
    this.currentState,
    this.currentCity,
    this.disableCountry = false,
    this.countryFilter,
    this.excludeCountries,
    this.favoriteCountries,
    this.countrySearchPlaceholder = 'Search Country',
    this.stateSearchPlaceholder = 'Search State',
    this.citySearchPlaceholder = 'Search City',
    this.countryDropdownLabel = 'Country',
    this.stateDropdownLabel = 'State',
    this.cityDropdownLabel = 'City',
    this.noResultsText = 'No results found',
    this.loadErrorText = 'The list could not be loaded',
    this.retryText = 'Try again',
  });

  /// Reads and changes the selection from code.
  final CscPickerController? controller;

  /// Where the data comes from. Ignored when there is a [controller], which
  /// has its own.
  final CscRepository? repository;

  /// Called with the whole selection whenever any part of it changes.
  final ValueChanged<CscSelection>? onChanged;

  /// Called with the name of the new country, or an empty string when it is
  /// cleared.
  ///
  /// With [CountryFlag.ENABLE] the name has the flag and four spaces in front,
  /// as it always had. Use [onChanged] for the plain name and the ISO codes.
  final ValueChanged<String>? onCountryChanged;

  /// Called with the English name of the new state, or null when it is
  /// cleared, which also happens when the country changes.
  final ValueChanged<String?>? onStateChanged;

  /// Called with the name of the new city, or null when it is cleared, which
  /// also happens when the country or state changes.
  final ValueChanged<String?>? onCityChanged;

  /// Returns an error to show below the picker, or null if the selection is
  /// fine. See [CSCPicker.required] for a ready-made one.
  final FormFieldValidator<CscSelection>? validator;

  /// Called when the surrounding [Form] is saved.
  final FormFieldSetter<CscSelection>? onSaved;

  /// When to run [validator] without being asked to.
  final AutovalidateMode? autovalidateMode;

  /// Whether the picker responds to the user.
  final bool enabled;

  /// Style of a selected name in its field.
  final TextStyle? selectedItemStyle;

  /// Style of the label in a field without a selection. Defaults to
  /// [selectedItemStyle].
  final TextStyle? dropdownLabelStyle;

  /// Style of the heading above the list of choices.
  final TextStyle? dropdownHeadingStyle;

  /// Style of the choices.
  final TextStyle? dropdownItemStyle;

  /// Decoration of a field.
  final BoxDecoration? dropdownDecoration;

  /// Decoration of a disabled field.
  final BoxDecoration? disabledDropdownDecoration;

  /// Replaces the arrow at the end of a field.
  final Widget? dropdownIcon;

  /// Draws the fields like a [TextField] with this decoration, so that they
  /// match the other inputs of a form.
  ///
  /// The label is filled in, and so is the icon unless there is a suffix icon.
  /// Replaces [dropdownDecoration] and [disabledDropdownDecoration].
  final InputDecoration? inputDecoration;

  /// Like [inputDecoration], but with a decoration for each field, for example
  /// to give them different icons.
  final InputDecoration Function(CscField field)? inputDecorationBuilder;

  /// Height of each field. By default 48, or more if the text needs it.
  final double? fieldHeight;

  /// Space around the text in a field.
  final EdgeInsetsGeometry? selectedItemPadding;

  /// Corner radius of the search box.
  final double? searchBarRadius;

  /// Corner radius of the dialog or bottom sheet.
  final double? dropdownDialogRadius;

  /// Replaces the theme of the app.
  ///
  /// Useful in an app that still uses `package:flutter/material.dart`, whose
  /// theme colors the picker cannot read.
  final ThemeData? theme;

  /// Space between the fields.
  final double spacing;

  /// Places the fields, in place of [layout] and [spacing].
  ///
  /// The result can hold other widgets too, such as the rest of a form:
  ///
  /// ```dart
  /// CSCPicker(
  ///   layoutBuilder: (context, fields) => Column(
  ///     children: [
  ///       fields.country,
  ///       TextFormField(),
  ///       Row(
  ///         children: [
  ///           Expanded(child: fields.state),
  ///           Expanded(child: fields.city),
  ///         ],
  ///       ),
  ///     ],
  ///   ),
  /// )
  /// ```
  ///
  /// A validation error is shown below the first field that needs attention.
  final CscLayoutBuilder? layoutBuilder;

  /// Draws the fields, in place of the default look.
  final CscFieldBuilder? fieldBuilder;

  /// Draws the choices, in place of the default look.
  final CscItemBuilder? itemBuilder;

  /// Draws the flags, in place of the built-in pictures.
  ///
  /// ```dart
  /// flagBuilder: (context, country) => CscCountryFlag.circle(country.iso2)
  /// ```
  final CscFlagBuilder? flagBuilder;

  /// Where to show flags.
  final CountryFlag flagState;

  /// How the fields are arranged.
  final Layout layout;

  /// Whether the choices open in a dialog or a bottom sheet.
  final CscPickerMode pickerMode;

  /// Which administrative level the state field lists.
  final CscStateLevel stateLevel;

  /// Language for the names of countries and states, for example
  /// `Localizations.localeOf(context)`. English when null.
  ///
  /// This changes what is displayed. Callbacks always report English names.
  final Locale? nameLocale;

  /// Whether there is a country field.
  ///
  /// Without one, set the country with [defaultCountry], [currentCountry] or a
  /// [controller].
  final bool showCountry;

  /// Whether there is a state field.
  final bool showStates;

  /// Whether there is a city field. Without a state field it lists the cities
  /// of the whole country.
  final bool showCities;

  /// Whether a field with a selection has a button to clear it.
  final bool showClearButton;

  /// Whether the search box takes the focus, and so opens the keyboard, as
  /// soon as the choices are shown.
  final bool autofocusSearch;

  /// Country to select at first. Reported to the callbacks.
  final CscCountry? defaultCountry;

  /// Name or ISO code of the selected country. Not reported to the callbacks.
  ///
  /// The picker follows later changes to this, [currentState] and
  /// [currentCity]. For more control use a [controller].
  final String? currentCountry;

  /// Name or ISO 3166-2 code of the selected state.
  final String? currentState;

  /// Name of the selected city.
  final String? currentCity;

  /// Whether to keep the user from changing the country.
  final bool disableCountry;

  /// Lists only these countries, in this order.
  final List<CscCountry>? countryFilter;

  /// Leaves out these countries.
  final List<CscCountry>? excludeCountries;

  /// Countries to repeat at the top of the list.
  final List<CscCountry>? favoriteCountries;

  /// Hint in the search box for countries.
  final String countrySearchPlaceholder;

  /// Hint in the search box for states.
  final String stateSearchPlaceholder;

  /// Hint in the search box for cities.
  final String citySearchPlaceholder;

  /// Label of the country field.
  final String countryDropdownLabel;

  /// Label of the state field.
  final String stateDropdownLabel;

  /// Label of the city field.
  final String cityDropdownLabel;

  /// Shown when no choice matches the search.
  final String noResultsText;

  /// Shown when the choices cannot be loaded.
  final String loadErrorText;

  /// Label of the button for loading the choices again.
  final String retryText;

  /// A [validator] that demands a country, and a [state] and [city] wherever
  /// there are any to choose from.
  static FormFieldValidator<CscSelection> required({
    String message = 'Please complete your selection',
    bool state = true,
    bool city = true,
  }) {
    return (selection) {
      final country = selection?.country;
      if (country == null) return message;
      if (!country.hasStates) return null;
      final chosen = selection?.state;
      if (state && chosen == null) return message;
      if (city && selection?.city == null && (chosen?.hasCities ?? true)) {
        return message;
      }
      return null;
    };
  }

  @override
  State<CSCPicker> createState() => CSCPickerState();
}

/// State of a [CSCPicker], for use with a `GlobalKey<CSCPickerState>`.
class CSCPickerState extends State<CSCPicker> {
  final _formKey = GlobalKey<_SelectionFieldState>();
  CscPickerController? _ownController;
  late CscSelection _last;
  late CscSelection _initial;
  bool _silent = false;
  bool _resetting = false;

  /// The controller in use.
  CscPickerController get controller => widget.controller ?? _ownController!;

  /// Clears the selection.
  void clear() => controller.clear();

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) _createController();
    controller.addListener(_onControllerChanged);
    _initial = _last = controller.value;
    if (_given(widget.currentCountry) != null) {
      unawaited(_applyCurrent(isInitial: true));
    } else if (widget.defaultCountry != null && controller.value.isEmpty) {
      unawaited(_applyDefault());
    }
  }

  void _createController([CscSelection initial = CscSelection.empty]) {
    _ownController = CscPickerController(
      repository: widget.repository,
      initial: initial,
    );
  }

  @override
  void didUpdateWidget(CSCPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget;
    if (old.controller != widget.controller) {
      final previous = old.controller ?? _ownController!;
      previous.removeListener(_onControllerChanged);
      if (widget.controller == null) {
        _createController(previous.value);
      } else {
        _ownController?.dispose();
        _ownController = null;
      }
      controller.addListener(_onControllerChanged);
      _last = controller.value;
      scheduleMicrotask(() => _formKey.currentState?.sync(controller.value));
    }

    if (_differs(old)) {
      final cleared =
          widget.currentCountry != old.currentCountry &&
          _given(widget.currentCountry) == null;
      unawaited(_applyCurrent(cleared: cleared));
    }
  }

  /// Whether the app passed a new current value that is not already selected.
  ///
  /// Apps often feed the callbacks back into these properties, so values that
  /// match the selection must not do anything.
  bool _differs(CSCPicker old) {
    final value = controller.value;
    if (widget.currentCountry != old.currentCountry) {
      final wanted = _given(widget.currentCountry);
      final country = value.country;
      if (wanted == null) {
        if (country != null) return true;
      } else if (country == null ||
          !(wanted == country.iso2 ||
              wanted == country.iso3 ||
              wanted == country.name ||
              wanted == _countryText(country))) {
        return true;
      }
    }
    return widget.currentState != old.currentState &&
            _given(widget.currentState) != value.state?.name ||
        widget.currentCity != old.currentCity &&
            _given(widget.currentCity) != value.city?.name;
  }

  static String? _given(String? text) =>
      text == null || text.trim().isEmpty ? null : text;

  Future<void> _applyCurrent({
    bool isInitial = false,
    bool cleared = false,
  }) async {
    final target = controller;
    final before = target.value;
    final country = _given(widget.currentCountry) ?? before.country?.iso2;
    var wanted = CscSelection.empty;
    if (country != null && !cleared) {
      final lookup = CscPickerController(repository: target.repository);
      final bool found;
      try {
        found = await lookup.select(
          country: country,
          state: widget.currentState,
          city: widget.currentCity,
        );
      } catch (error, stack) {
        _report(error, stack);
        return;
      } finally {
        lookup.dispose();
      }
      if (!found) {
        assert(() {
          debugPrint('CSCPicker: there is no country "$country".');
          return true;
        }());
        return;
      }
      wanted = lookup.value;
    } else {
      // Never notify during the build that called didUpdateWidget.
      await Future<void>.value();
    }
    // Anything that happened in the meantime is more recent.
    if (!mounted || controller != target || target.value != before) return;
    if (isInitial) _initial = wanted;
    _silent = true;
    target.value = wanted;
    _silent = false;
  }

  Future<void> _applyDefault() async {
    final target = controller;
    final CscCountryInfo? country;
    try {
      country = await target.repository.countryOf(widget.defaultCountry!);
    } catch (error, stack) {
      _report(error, stack);
      return;
    }
    if (!mounted || controller != target || !target.value.isEmpty) return;
    _initial = CscSelection(country: country);
    target.value = _initial;
  }

  void _report(Object error, StackTrace stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'csc_picker',
        context: ErrorDescription('while loading the initial selection'),
      ),
    );
  }

  @override
  void dispose() {
    controller.removeListener(_onControllerChanged);
    _ownController?.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    final previous = _last;
    final next = controller.value;
    if (previous == next) return;
    _last = next;
    setState(() {});
    if (_silent || _resetting) {
      _formKey.currentState?.sync(next);
    } else {
      final field = _formKey.currentState;
      field?.didChange(next);
      // Do not leave an error standing that has just been fixed.
      if (field?.hasError ?? false) field!.validate();
    }
    if (_silent) return;

    final countryChanged = previous.country != next.country;
    if (countryChanged) {
      final country = next.country;
      widget.onCountryChanged?.call(
        country == null ? '' : _countryText(country),
      );
    }
    if (countryChanged || previous.state != next.state) {
      widget.onStateChanged?.call(next.state?.name);
    }
    if (countryChanged || previous.city != next.city) {
      widget.onCityChanged?.call(next.city?.name);
    }
    widget.onChanged?.call(next);
  }

  String _countryText(CscCountryInfo country) =>
      widget.flagState == CountryFlag.ENABLE
      ? '${country.flag}    ${country.name}'
      : country.name;

  void _reset() {
    _resetting = true;
    controller.value = _initial;
    _resetting = false;
  }

  // Choices

  Future<List<CscItem>> _loadCountries() async {
    final all = await controller.repository.countries();
    final byCode = {for (final country in all) country.iso2: country};
    final filter = widget.countryFilter;
    final excluded = {...?widget.excludeCountries?.map((c) => c.iso2)};
    final locale = widget.nameLocale;
    // An empty filter means no filter, as it always did.
    final listed = [
      for (final country
          in filter == null || filter.isEmpty
              ? all
              : [for (final c in filter) ?byCode[c.iso2]])
        if (!excluded.contains(country.iso2)) country,
    ];
    final available = {for (final country in listed) country.iso2};
    CscItem item(CscCountryInfo country) => CscItem(
      field: CscField.country,
      value: country,
      title: country.localizedName(locale),
      flag: widget.flagState == CountryFlag.DISABLE ? null : country.flag,
      searchTerms: [country.name, ?country.nativeName, ?country.legacyName],
      codes: [
        country.iso2,
        country.iso3,
        country.phoneCode,
        '+${country.phoneCode}',
      ],
      isSelected: country == controller.country,
    );
    final items = listed.map(item).toList();
    if (locale != null && (filter == null || filter.isEmpty)) _sort(items);
    return [
      for (final favorite in _favorites)
        if (available.contains(favorite.iso2)) item(byCode[favorite.iso2]!),
      ...items,
    ];
  }

  List<CscCountry> get _favorites {
    final filter = widget.countryFilter;
    return [
      for (final country in {...?widget.favoriteCountries})
        if ((filter == null || filter.isEmpty || filter.contains(country)) &&
            !(widget.excludeCountries?.contains(country) ?? false))
          country,
    ];
  }

  Future<List<CscItem>> _loadStates() async {
    final country = controller.country!;
    final states = await controller.repository.states(
      country.iso2,
      level: widget.stateLevel,
    );
    final locale = widget.nameLocale;
    final counts = <String, int>{};
    for (final state in states) {
      counts.update(state.name, (n) => n + 1, ifAbsent: () => 1);
    }
    final items = <CscItem>[];
    for (final state in states) {
      final parentId = state.parentId;
      final parent = counts[state.name]! > 1 && parentId != null
          ? await controller.repository.stateById(country.iso2, parentId)
          : null;
      items.add(
        CscItem(
          field: CscField.state,
          value: state,
          title: state.localizedName(locale),
          subtitle: parent?.localizedName(locale),
          searchTerms: [state.name, ?state.nativeName, ?state.legacyName],
          codes: [if (state.code.isNotEmpty) state.code],
          isSelected: state == controller.state,
        ),
      );
    }
    if (locale != null) _sort(items);
    return items;
  }

  Future<List<CscItem>> _loadCities() async {
    final repository = controller.repository;
    final country = controller.country!;
    final state = controller.state;
    final wholeCountry = !widget.showStates;
    final cities = wholeCountry
        ? await repository.citiesOfCountry(country.iso2)
        : await repository.cities(state!);
    final stateNames = <int, String?>{};
    if (wholeCountry) {
      for (final id in {for (final city in cities) city.stateId!}) {
        final owner = await repository.stateById(country.iso2, id);
        stateNames[id] = owner?.localizedName(widget.nameLocale);
      }
    }
    return [
      for (final city in cities)
        CscItem(
          field: CscField.city,
          value: city,
          title: city.name,
          subtitle: stateNames[city.stateId],
          isSelected: city == controller.city,
        ),
    ];
  }

  static void _sort(List<CscItem> items) =>
      items.sort((a, b) => foldText(a.title).compareTo(foldText(b.title)));

  Future<void> _open(BuildContext context, CscField field) async {
    final target = controller;
    final opened = target.value;
    final (title, hint, load) = switch (field) {
      CscField.country => (
        widget.countryDropdownLabel,
        widget.countrySearchPlaceholder,
        _loadCountries,
      ),
      CscField.state => (
        widget.stateDropdownLabel,
        widget.stateSearchPlaceholder,
        _loadStates,
      ),
      CscField.city => (
        widget.cityDropdownLabel,
        widget.citySearchPlaceholder,
        _loadCities,
      ),
    };
    final picked = await showChoiceList(
      context: context,
      load: load,
      pinned: field == CscField.country ? _favorites.length : 0,
      style: ChoiceListStyle(
        title: title,
        searchHint: hint,
        noResultsText: widget.noResultsText,
        loadErrorText: widget.loadErrorText,
        retryText: widget.retryText,
        mode: widget.pickerMode,
        headingStyle: widget.dropdownHeadingStyle,
        itemStyle: widget.dropdownItemStyle,
        searchBarRadius: widget.searchBarRadius,
        radius: widget.dropdownDialogRadius,
        itemBuilder: widget.itemBuilder,
        flagBuilder: widget.flagBuilder,
        autofocus: widget.autofocusSearch,
        theme: widget.theme,
      ),
    );
    // Ignore a choice made for a selection that has since been replaced.
    if (picked == null || !mounted) return;
    if (controller != target || target.value != opened) return;

    switch (picked.value) {
      case final CscCountryInfo country:
        if (country != target.country) {
          target.value = CscSelection(country: country);
        }
      case final CscStateInfo state:
        if (state != target.state) {
          target.value = CscSelection(country: target.country, state: state);
        }
      case final CscCityInfo city:
        var state = target.state;
        if (!widget.showStates && city.stateId != null) {
          state = await target.repository.stateById(
            city.countryCode,
            city.stateId!,
          );
          if (!mounted || target.value != opened) return;
        }
        target.value = CscSelection(
          country: target.country,
          state: state,
          city: city,
        );
    }
  }

  // Widgets

  @override
  Widget build(BuildContext context) {
    return CscHostScope(
      theme: widget.theme,
      child: _SelectionField(
        key: _formKey,
        initialValue: controller.value,
        validator: widget.validator,
        onSaved: widget.onSaved,
        autovalidateMode: widget.autovalidateMode,
        enabled: widget.enabled,
        onResetSelection: _reset,
        builder: (field) {
          final error = field.errorText;
          if (widget.layoutBuilder case final layoutBuilder?) {
            return layoutBuilder(
              field.context,
              _buildSeparateFields(field.context, error),
            );
          }
          return _withError(
            field.context,
            _buildFields(field.context, error != null),
            error,
          );
        },
      ),
    );
  }

  Widget _withError(BuildContext context, Widget child, String? error) {
    if (error == null) return child;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 12, 0),
          child: Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The fields for a [CSCPicker.layoutBuilder], with [error] below the first
  /// one that can still be filled in, or else below the last one.
  CscFields _buildSeparateFields(BuildContext context, String? error) {
    final value = controller.value;
    final shown = [
      if (widget.showCountry) CscField.country,
      if (widget.showStates) CscField.state,
      if (widget.showCities) CscField.city,
    ];
    final empty = shown.where(
      (field) => switch (field) {
        CscField.country => value.country == null,
        CscField.state => value.state == null,
        CscField.city => value.city == null,
      },
    );
    final marked = empty.firstOrNull ?? shown.lastOrNull;
    Widget build(CscField field) {
      if (!shown.contains(field)) return const SizedBox.shrink();
      final message = field == marked ? error : null;
      // An input decoration shows the message itself, like a text field does.
      if (widget.fieldBuilder == null && _decorationOf(field) != null) {
        return _buildField(context, field, false, message);
      }
      return _withError(
        context,
        _buildField(context, field, error != null),
        message,
      );
    }

    return CscFields(
      country: build(CscField.country),
      state: build(CscField.state),
      city: build(CscField.city),
    );
  }

  Widget _buildFields(BuildContext context, bool hasError) {
    final country = widget.showCountry
        ? _buildField(context, CscField.country, hasError)
        : null;
    final state = widget.showStates
        ? _buildField(context, CscField.state, hasError)
        : null;
    final city = widget.showCities
        ? _buildField(context, CscField.city, hasError)
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: widget.spacing,
      children: [
        if (widget.layout == Layout.horizontal &&
            country != null &&
            state != null)
          Row(
            spacing: widget.spacing,
            children: [
              Expanded(child: country),
              Expanded(child: state),
            ],
          )
        else ...[
          ?country,
          ?state,
        ],
        ?city,
      ],
    );
  }

  InputDecoration? _decorationOf(CscField field) =>
      widget.inputDecorationBuilder?.call(field) ?? widget.inputDecoration;

  Widget _buildField(
    BuildContext context,
    CscField field,
    bool hasError, [
    String? errorText,
  ]) {
    final value = controller.value;
    final locale = widget.nameLocale;
    final (label, text, available, clear) = switch (field) {
      CscField.country => (
        widget.countryDropdownLabel,
        value.country?.localizedName(locale),
        !widget.disableCountry,
        controller.clear,
      ),
      CscField.state => (
        widget.stateDropdownLabel,
        value.state?.localizedName(locale),
        value.country?.hasStates ?? false,
        controller.clearState,
      ),
      CscField.city => (
        widget.cityDropdownLabel,
        value.city?.name,
        widget.showStates
            ? value.state?.hasCities ?? false
            : value.country?.hasStates ?? false,
        // A state that the user cannot see goes together with the city.
        widget.showStates ? controller.clearCity : controller.clearState,
      ),
    };
    final enabled = widget.enabled && available;
    final details = CscFieldDetails(
      field: field,
      label: label,
      text: text,
      flag: field == CscField.country && widget.flagState == CountryFlag.ENABLE
          ? value.country?.flag
          : null,
      country: field == CscField.country ? value.country : null,
      open: enabled ? () => _open(context, field) : null,
      clear: enabled && widget.showClearButton && text != null ? clear : null,
    );
    return widget.fieldBuilder?.call(context, details) ??
        SelectorField(
          details: details,
          flag: switch (details) {
            CscFieldDetails(:final country?, flag: _?) => buildFlag(
              context,
              country,
              widget.flagBuilder,
              24,
            ),
            _ => null,
          },
          // Only what is still missing is wrong.
          hasError: hasError && text == null && enabled,
          inputDecoration: _decorationOf(field),
          errorText: errorText,
          height: widget.fieldHeight,
          padding: widget.selectedItemPadding,
          textStyle: widget.selectedItemStyle,
          labelStyle: widget.dropdownLabelStyle,
          decoration: widget.dropdownDecoration,
          disabledDecoration: widget.disabledDropdownDecoration,
          icon: widget.dropdownIcon,
          clearTooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
        );
  }
}

/// Connects the picker to the [Form] around it.
class _SelectionField extends FormField<CscSelection> {
  const _SelectionField({
    super.key,
    required super.builder,
    super.initialValue,
    super.validator,
    super.onSaved,
    super.autovalidateMode,
    super.enabled,
    required this.onResetSelection,
  });

  final VoidCallback onResetSelection;

  @override
  FormFieldState<CscSelection> createState() => _SelectionFieldState();
}

class _SelectionFieldState extends FormFieldState<CscSelection> {
  /// Takes over a value that did not come from the user.
  void sync(CscSelection value) => setState(() => setValue(value));

  @override
  void reset() {
    super.reset();
    (widget as _SelectionField).onResetSelection();
  }
}

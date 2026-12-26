import 'package:flutter/foundation.dart';

import 'csc_country.dart';
import 'models.dart';
import 'repository.dart';

/// Reads and changes the selection of a picker from code.
///
/// ```dart
/// final controller = CscPickerController();
/// await controller.select(country: 'AE', state: 'Dubai');
/// controller.clear();
/// ```
///
/// Dispose it when it is no longer needed.
class CscPickerController extends ChangeNotifier {
  /// Creates a controller, with [initial] already selected.
  CscPickerController({
    CscSelection initial = CscSelection.empty,
    CscRepository? repository,
  }) : _value = initial,
       repository = repository ?? CscRepository.instance;

  /// Where names and codes are looked up.
  final CscRepository repository;

  CscSelection _value;
  int _request = 0;
  bool _disposed = false;

  /// The current selection.
  CscSelection get value => _value;

  /// Replaces the selection.
  set value(CscSelection value) {
    _request++;
    if (value == _value) return;
    _value = value;
    notifyListeners();
  }

  /// The selected country.
  CscCountryInfo? get country => _value.country;

  /// The selected state.
  CscStateInfo? get state => _value.state;

  /// The selected city.
  CscCityInfo? get city => _value.city;

  /// Selects by name or ISO code. Anything left out is cleared.
  ///
  /// [country] also accepts names with a flag in front and names from before
  /// version 1.0, so stored values keep working. A [state] or [city] that is
  /// not in the data is kept as given.
  ///
  /// Returns whether [country] was found. If the selection changes again
  /// before the lookup ends, the later change wins.
  Future<bool> select({
    required String country,
    String? state,
    String? city,
  }) async {
    final request = ++_request;
    final countryInfo = await repository.findCountry(country);
    if (countryInfo == null) return false;

    CscStateInfo? stateInfo;
    if (state != null && state.trim().isNotEmpty) {
      stateInfo =
          await repository.findState(countryInfo.iso2, state) ??
          CscStateInfo(name: state.trim(), countryCode: countryInfo.iso2);
    }
    CscCityInfo? cityInfo;
    if (city != null && city.trim().isNotEmpty) {
      cityInfo =
          (stateInfo?.id == null
              ? null
              : await repository.findCity(stateInfo!, city)) ??
          CscCityInfo(
            name: city.trim(),
            countryCode: countryInfo.iso2,
            stateId: stateInfo?.id,
          );
    }
    if (request == _request && !_disposed) {
      value = CscSelection(
        country: countryInfo,
        state: stateInfo,
        city: cityInfo,
      );
    }
    return true;
  }

  /// Selects [country] and clears the state and city.
  Future<bool> selectCountry(CscCountry country) =>
      select(country: country.iso2);

  /// Clears everything.
  void clear() => value = CscSelection.empty;

  /// Clears the state and city.
  void clearState() => value = CscSelection(country: country);

  /// Clears the city.
  void clearCity() => value = CscSelection(country: country, state: state);

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

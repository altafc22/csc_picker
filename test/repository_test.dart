import 'package:csc_picker/csc_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fails on the first read only.
class _FlakyBundle extends CachingAssetBundle {
  bool failed = false;

  @override
  Future<ByteData> load(String key) async {
    if (!failed) {
      failed = true;
      throw FlutterError('offline');
    }
    return rootBundle.load(key);
  }
}

/// Adds a language and a city.
class _CustomRepository extends CscRepository {
  @override
  Future<List<Map<String, dynamic>>> loadRows(String file) async {
    final rows = await super.loadRows(file);
    if (file == 'countries') {
      final row = rows.firstWhere((row) => row['iso2'] == 'PK');
      (row['tr'] as Map)['ur'] = 'پاکستان';
    } else if (file == 'AE') {
      final row = rows.firstWhere((row) => row['name'] == 'Dubai');
      (row['cities'] as List).add('My town');
    }
    return rows;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repository = CscRepository();

  Future<CscStateInfo> state(String iso2, String name) async =>
      (await repository.findState(iso2, name))!;

  test('every constant has a country, and every country a constant', () async {
    final countries = await repository.countries();
    expect(countries, hasLength(250));
    expect(
      {for (final country in countries) country.iso2},
      {for (final constant in CscCountry.values) constant.iso2},
    );
  });

  test('every data file loads and its cities have a country', () async {
    for (final country in await repository.countries()) {
      final states = await repository.states(country.iso2);
      expect(states.isNotEmpty, country.hasStates, reason: country.name);
      for (final state in states) {
        final cities = await repository.cities(state);
        expect(cities.isNotEmpty, state.hasCities, reason: '$country $state');
      }
    }
  });

  test('countries carry their reference data', () async {
    final uae = (await repository.findCountry('AE'))!;
    expect(uae.name, 'United Arab Emirates');
    expect(uae.iso3, 'ARE');
    expect(uae.phoneCode, '971');
    expect(uae.currency, 'AED');
    expect(uae.flag, '🇦🇪');
    expect(uae.constant, CscCountry.United_Arab_Emirates);
    expect(uae.localizedName(const Locale('de')), contains('Emirate'));
    expect(uae.localizedName(const Locale('xx')), uae.name);
  });

  test('finds countries by code, name, old name and with a flag', () async {
    for (final query in [
      'IN',
      'ind',
      'India',
      'india',
      '🇮🇳    India',
      'Indien',
    ]) {
      expect((await repository.findCountry(query))?.iso2, 'IN', reason: query);
    }
    expect((await repository.findCountry('Swaziland'))?.name, 'Eswatini');
    expect((await repository.findCountry('Korea South'))?.iso2, 'KR');
    expect(await repository.findCountry('Atlantis'), isNull);
    expect(await repository.findCountry(''), isNull);
  });

  test('finds states by name, code and old name', () async {
    expect((await state('AE', 'dubai')).code, 'AE-DU');
    expect((await state('AE', 'AE-DU')).name, 'Dubai');
    expect((await state('AE', 'Sharjah Emirate')).name, 'Sharjah');
  });

  test('lists Italian regions including the cities of provinces', () async {
    final regions = await repository.states('IT');
    expect(regions, hasLength(20));
    final tuscany = await state('IT', 'Tuscany');
    final names = (await repository.cities(tuscany)).map((c) => c.name);
    expect(names, containsAll(['Siena', 'Pisa']));
    expect(names.toSet(), hasLength(names.length));

    final detailed = await repository.states(
      'IT',
      level: CscStateLevel.detailed,
    );
    expect(detailed.map((s) => s.name), contains('Siena'));
    expect(detailed.map((s) => s.name), isNot(contains('Tuscany')));
  });

  test('uses counties in Ireland unless told otherwise', () async {
    final counties = await repository.states('IE');
    expect(counties.map((s) => s.name), contains('Cork'));
    final provinces = await repository.states('IE', level: CscStateLevel.top);
    expect(provinces, hasLength(4));
  });

  test('includes the cities reported as missing', () async {
    Future<List<String>> cities(String iso2) async => [
      for (final city in await repository.citiesOfCountry(iso2)) city.name,
    ];
    expect(await cities('UA'), contains('Kyiv')); // #69
    expect(await cities('NZ'), contains('Stratford')); // #70
    expect(
      await cities('BD'),
      containsAll(['Dhaka', 'Ishurdi', 'Parbatipur', 'Lālmohan']), // #53
    );
    expect(await cities('MR'), contains('Nouakchott'));
    expect(await cities('NG'), isNotEmpty);
    final tunisia = await repository.states('TN');
    expect(tunisia.map((s) => s.name), contains('Nabeul')); // #54
    final puglia = await state('IT', 'Puglia');
    expect(puglia.localizedName(const Locale('it')), 'Puglia'); // #86
  });

  test('repeats no city within a state (#63)', () async {
    for (final country in await repository.countries()) {
      for (final state in await repository.states(country.iso2)) {
        final names = [for (final c in await repository.cities(state)) c.name];
        expect(names.toSet().length, names.length, reason: '$country $state');
      }
    }
  });

  test('can be extended with other data (#35)', () async {
    final custom = _CustomRepository();
    final pakistan = (await custom.findCountry('PK'))!;
    expect(pakistan.localizedName(const Locale('ur')), 'پاکستان');
    final dubai = (await custom.findState('AE', 'Dubai'))!;
    expect((await custom.findCity(dubai, 'My town'))?.name, 'My town');
  });

  test('tries again after a failure', () async {
    final flaky = CscRepository(bundle: _FlakyBundle());
    await expectLater(flaky.countries(), throwsFlutterError);
    expect(await flaky.countries(), hasLength(250));
  });

  group('controller', () {
    test('selects and clears', () async {
      final controller = CscPickerController(repository: repository);
      addTearDown(controller.dispose);
      var changes = 0;
      controller.addListener(() => changes++);

      expect(
        await controller.select(country: 'AE', state: 'Dubai', city: 'Dubai'),
        isTrue,
      );
      expect(changes, 1);
      expect(controller.value.isComplete, isTrue);
      expect(controller.value.format(), 'Dubai, Dubai, United Arab Emirates');
      expect(controller.value.toJson()['stateCode'], 'AE-DU');

      controller.clearCity();
      expect(controller.city, isNull);
      expect(controller.state, isNotNull);
      controller.clear();
      expect(controller.value.isEmpty, isTrue);
    });

    test('keeps names it does not know', () async {
      final controller = CscPickerController(repository: repository);
      addTearDown(controller.dispose);
      await controller.select(country: 'AE', state: 'Dubai', city: 'My town');
      expect(controller.city?.name, 'My town');
    });

    test('ignores an unknown country', () async {
      final controller = CscPickerController(repository: repository);
      addTearDown(controller.dispose);
      await controller.selectCountry(CscCountry.India);
      expect(await controller.select(country: 'Atlantis'), isFalse);
      expect(controller.country?.iso2, 'IN');
    });

    test('lets the latest change win', () async {
      final controller = CscPickerController(repository: CscRepository());
      addTearDown(controller.dispose);
      final slow = controller.select(country: 'US', state: 'Texas');
      controller.clear();
      await slow;
      expect(controller.value.isEmpty, isTrue);
    });
  });

  test('is complete when there is nothing further to select', () {
    const territory = CscCountryInfo(name: 'Tokelau', iso2: 'TK');
    const country = CscCountryInfo(name: 'X', iso2: 'XX', hasStates: true);
    const state = CscStateInfo(name: 'Y', countryCode: 'XX');
    expect(const CscSelection(country: territory).isComplete, isTrue);
    expect(const CscSelection(country: country).isComplete, isFalse);
    expect(
      const CscSelection(country: country, state: state).isComplete,
      isTrue,
    );
    final required = CSCPicker.required(message: 'no');
    expect(required(null), 'no');
    expect(required(const CscSelection(country: territory)), isNull);
    expect(required(const CscSelection(country: country)), 'no');
    expect(
      required(const CscSelection(country: country, state: state)),
      isNull,
    );
  });

  test('lists Sharqia in Egypt, with or without the article', () async {
    final repository = CscRepository();
    for (final query in ['Sharqia', 'Al-Sharqia', 'الشرقية', 'EG-SHR']) {
      final state = await repository.findState('EG', query);
      expect(state?.code, 'EG-SHR', reason: query);
    }
    expect(await repository.findState('EG', 'Al-Nowhere'), isNull);
  });

  test('lists the city that a state is named after', () async {
    final repository = CscRepository();
    for (final (iso2, state, city) in [
      ('MG', 'Antananarivo', 'Antananarivo'),
      ('PY', 'Asuncion', 'Asuncion'),
      ('KZ', 'Shymkent', 'Shymkent'),
      ('TR', 'Konya', 'Konya'),
      ('EG', 'Al-Sharqia', 'Zagazig'),
    ]) {
      final found = (await repository.findState(iso2, state))!;
      expect(
        await repository.findCity(found, city),
        isNotNull,
        reason: '$city, $iso2',
      );
    }
  });
}

import 'package:csc_picker/csc_picker.dart';
import 'package:csc_picker_map/csc_picker_map.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<String> match(
    CscPlace place, {
    CscStateLevel level = CscStateLevel.automatic,
  }) async =>
      (await matchCscPlace(place, stateLevel: level))?.format() ?? 'nothing';

  test('matches the state by code and the city by name', () async {
    expect(
      await match(
        const CscPlace(
          countryCode: 'AE',
          stateCodes: ['AE-DU'],
          stateNames: ['Dubai Emirate'],
          cityNames: ['Dubai'],
        ),
      ),
      'Dubai, Dubai, United Arab Emirates',
    );
  });

  test('sees past words like City of', () async {
    expect(
      await match(
        const CscPlace(
          countryCode: 'US',
          stateCodes: ['US-NY'],
          cityNames: ['City of New York'],
        ),
      ),
      startsWith('New York'),
    );
    expect(
      await match(
        const CscPlace(
          countryCode: 'AE',
          stateNames: ['Abu Dhabi Emirate'],
          cityNames: ['Al Ain'],
        ),
      ),
      'Al Ain City, Abu Dhabi, United Arab Emirates',
    );
    expect(
      await match(
        const CscPlace(
          countryCode: 'IE',
          stateNames: ['County Cork'],
          cityNames: ['Cork'],
        ),
      ),
      'Cork, Cork, Ireland',
    );
  });

  test('returns the level that the picker lists', () async {
    const siena = CscPlace(
      countryCode: 'IT',
      stateCodes: ['IT-SI'],
      cityNames: ['Siena'],
    );
    expect(await match(siena), 'Siena, Tuscany, Italy');
    expect(
      await match(siena, level: CscStateLevel.detailed),
      'Siena, Siena, Italy',
    );
  });

  test('allows for small differences in spelling', () async {
    expect(
      await match(
        const CscPlace(
          countryCode: 'AE',
          stateCodes: ['AE-AZ'],
          cityNames: ['Musaffah'],
        ),
      ),
      'Mussafah, Abu Dhabi, United Arab Emirates',
    );
  });

  test('keeps a city that is not in the data', () async {
    final selection = (await matchCscPlace(
      const CscPlace(
        countryCode: 'IN',
        stateCodes: ['IN-GA'],
        cityNames: ['Xyzzyville'],
      ),
    ))!;
    expect(selection.city?.name, 'Xyzzyville');
    expect(selection.state?.name, 'Goa');
    expect(selection.isComplete, isTrue);
  });

  test('knows territories with a country of their own', () async {
    expect(
      await match(
        const CscPlace(
          countryCode: 'CN',
          stateCodes: ['CN-HK'],
          stateNames: ['Hong Kong'],
          otherNames: ['Central and Western District', 'Central'],
        ),
      ),
      'Central, Central and Western, Hong Kong S.A.R.',
    );
    expect(
      await match(const CscPlace(countryCode: 'US', stateCodes: ['US-PR'])),
      'Puerto Rico',
    );
  });

  test('copes with little or nothing to go on', () async {
    expect(await match(const CscPlace(countryCode: 'NP')), 'Nepal');
    expect(await match(const CscPlace(countryCode: 'ZZ')), 'nothing');
    expect(
      await match(const CscPlace(countryCode: 'TK', cityNames: ['Atafu'])),
      'Tokelau',
    );
  });
}

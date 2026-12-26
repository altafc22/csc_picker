import 'package:csc_picker/csc_picker.dart';
import 'package:csc_picker/src/selector_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, Widget picker) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: picker)));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('there is a flag for every country', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final countries = await CscRepository.instance.countries();
    expect(countries.where((c) => !CscCountryFlag.has(c.iso2)), isEmpty);
    expect(countries, hasLength(250));
  });

  testWidgets('the field shows a picture, or what you draw', (tester) async {
    await _pump(
      tester,
      const CSCPicker(defaultCountry: CscCountry.United_Arab_Emirates),
    );
    expect(find.byType(CscCountryFlag), findsOneWidget);
    await _pump(
      tester,
      CSCPicker(
        defaultCountry: CscCountry.United_Arab_Emirates,
        flagBuilder: (context, country) => Text(country.flag),
      ),
    );
    expect(find.byType(CscCountryFlag), findsNothing);
    expect(find.text('🇦🇪'), findsOneWidget);
    await _pump(
      tester,
      const CSCPicker(
        defaultCountry: CscCountry.United_Arab_Emirates,
        flagState: CountryFlag.DISABLE,
      ),
    );
    expect(find.byType(CscCountryFlag), findsNothing);
  });

  testWidgets('a flag does not make a field higher', (tester) async {
    for (final look in [
      null,
      const InputDecoration(border: OutlineInputBorder()),
      const InputDecoration(filled: true),
      const InputDecoration(border: OutlineInputBorder(), isDense: true),
    ]) {
      final heights = <double>{};
      for (final flags in CountryFlag.values) {
        await _pump(
          tester,
          CSCPicker(
            key: UniqueKey(),
            showStates: false,
            showCities: false,
            defaultCountry: CscCountry.India,
            flagState: flags,
            inputDecoration: look,
          ),
        );
        heights.add(tester.getSize(find.byType(SelectorField)).height);
      }
      expect(heights, hasLength(1), reason: '$look');
    }
  });

  testWidgets('a code without a picture takes the same space', (tester) async {
    await tester.pumpWidget(const Center(child: CscCountryFlag('ZZ')));
    expect(tester.getSize(find.byType(SizedBox)), const Size(24, 18));
  });
}

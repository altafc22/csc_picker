import 'package:csc_picker/csc_picker.dart';
// The picker must also work in apps that have not migrated.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart' as legacy;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _BrokenBundle extends CachingAssetBundle {
  bool broken = true;

  @override
  Future<ByteData> load(String key) =>
      broken ? throw FlutterError('offline') : rootBundle.load(key);
}

/// Lets real file reads finish, then draws the result.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Future<void> pump(WidgetTester tester, Widget child, {ThemeData? theme}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
  await settle(tester);
}

Future<void> choose(WidgetTester tester, String field, String name) async {
  await tester.tap(find.text(field).last);
  await tester.pump();
  await settle(tester);
  await tester.enterText(find.byType(TextField).last, name);
  await tester.pump();
  await tester.tap(find.widgetWithText(ListTile, name).first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('selects a country, state and city', (tester) async {
    final log = <String>[];
    CscSelection? selection;
    await pump(
      tester,
      CSCPicker(
        onCountryChanged: (v) => log.add('country $v'),
        onStateChanged: (v) => log.add('state $v'),
        onCityChanged: (v) => log.add('city $v'),
        onChanged: (v) => selection = v,
      ),
    );
    await choose(tester, 'Country', 'United Arab Emirates');
    await choose(tester, 'State', 'Abu Dhabi');
    await choose(tester, 'City', 'Ghayathi');
    expect(log, [
      'country 🇦🇪    United Arab Emirates',
      'state null',
      'city null',
      'state Abu Dhabi',
      'city Ghayathi',
    ]);
    expect(selection?.country?.iso2, 'AE');
    expect(selection?.isComplete, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('works without any callback (#52, #66)', (tester) async {
    await pump(tester, const CSCPicker());
    await choose(tester, 'Country', 'India');
    expect(find.text('India'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing the country clears the rest', (tester) async {
    final controller = CscPickerController();
    addTearDown(controller.dispose);
    await pump(tester, CSCPicker(controller: controller));
    await tester.runAsync(
      () => controller.select(country: 'IN', state: 'Goa', city: 'Panaji'),
    );
    await tester.pump();
    expect(find.text('Goa'), findsOneWidget);
    await choose(tester, 'India', 'Nepal');
    expect(controller.country?.iso2, 'NP');
    expect(controller.state, isNull);
    expect(controller.city, isNull);
  });

  testWidgets('reports the default country, with a filter', (tester) async {
    final countries = <String>[];
    await pump(
      tester,
      CSCPicker(
        flagState: CountryFlag.DISABLE,
        defaultCountry: CscCountry.Zimbabwe,
        countryFilter: const [CscCountry.India, CscCountry.Zimbabwe],
        onCountryChanged: countries.add,
      ),
    );
    expect(countries, ['Zimbabwe']);
    await tester.tap(find.text('Zimbabwe'));
    await settle(tester);
    expect(find.byType(ListTile), findsNWidgets(2));
  });

  testWidgets('shows current values quietly and follows them', (tester) async {
    var calls = 0;
    Widget picker(String? country, String? state) => CSCPicker(
      currentCountry: country,
      currentState: state,
      onChanged: (_) => calls++,
    );
    await pump(tester, picker('🇮🇳    India', 'Goa'));
    expect(find.text('Goa'), findsOneWidget);
    await pump(tester, picker('Nepal', null));
    expect(find.text('Nepal'), findsOneWidget);
    expect(find.text('Goa'), findsNothing);
    await pump(tester, picker(null, null));
    expect(find.text('Nepal'), findsNothing);
    expect(calls, 0);
  });

  testWidgets('allows feeding callbacks back into the values', (tester) async {
    String? country;
    String? state;
    String? city;
    await pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) => CSCPicker(
          currentCountry: country,
          currentState: state,
          currentCity: city,
          onCountryChanged: (v) => setState(() => country = v),
          onStateChanged: (v) => setState(() => state = v),
          onCityChanged: (v) => setState(() => city = v),
        ),
      ),
    );
    await choose(tester, 'Country', 'India');
    await choose(tester, 'State', 'Goa');
    await settle(tester);
    expect(find.text('India'), findsOneWidget);
    expect(find.text('Goa'), findsOneWidget);
    await choose(tester, 'India', 'Nepal');
    await settle(tester);
    expect(find.text('Nepal'), findsOneWidget);
    expect(find.text('Goa'), findsNothing);
    expect(state, isNull);
  });

  testWidgets('hides fields in both layouts (#39, #50, #76)', (tester) async {
    for (final layout in Layout.values) {
      await pump(tester, CSCPicker(layout: layout, showCities: false));
      expect(find.text('State'), findsOneWidget);
      expect(find.text('City'), findsNothing);
      await pump(
        tester,
        CSCPicker(layout: layout, showStates: false, showCities: false),
      );
      expect(find.text('State'), findsNothing);
      expect(tester.getSize(find.byType(CSCPicker)).height, lessThan(60));
    }
  });

  testWidgets('shows only the state of a fixed country (#28)', (tester) async {
    for (final layout in Layout.values) {
      await pump(
        tester,
        CSCPicker(
          key: ValueKey(layout),
          layout: layout,
          defaultCountry: CscCountry.India,
          showCountry: false,
          showCities: false,
        ),
      );
      expect(find.text('India'), findsNothing);
      await choose(tester, 'State', 'Goa');
      expect(find.text('Goa'), findsOneWidget);
    }
  });

  testWidgets('takes a height and an input decoration (#32)', (tester) async {
    await pump(
      tester,
      const CSCPicker(showStates: false, showCities: false, fieldHeight: 64),
    );
    final height = tester.getSize(find.byType(CSCPicker)).height;
    expect(height, inInclusiveRange(64, 66));

    await pump(
      tester,
      Column(
        children: const [
          TextField(decoration: InputDecoration(border: OutlineInputBorder())),
          CSCPicker(
            showStates: false,
            showCities: false,
            showClearButton: true,
            currentCountry: 'IN',
            inputDecoration: InputDecoration(border: OutlineInputBorder()),
          ),
        ],
      ),
    );
    expect(
      tester.getSize(find.byType(CSCPicker)).height,
      moreOrLessEquals(
        tester.getSize(find.byType(TextField)).height,
        epsilon: 1,
      ),
    );
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Country'), findsOneWidget);
    await choose(tester, 'Country', 'Nepal');
    expect(find.textContaining('Nepal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fields can go anywhere in a form', (tester) async {
    final form = GlobalKey<FormState>();
    final street = TextEditingController();
    addTearDown(street.dispose);
    await pump(
      tester,
      Form(
        key: form,
        child: CSCPicker(
          validator: CSCPicker.required(message: 'Needed'),
          inputDecorationBuilder: (field) => InputDecoration(
            border: const OutlineInputBorder(),
            prefixIcon: Icon(
              field == CscField.country ? Icons.public : Icons.place,
            ),
          ),
          layoutBuilder: (context, fields) => Column(
            children: [
              Row(
                children: [
                  Expanded(child: fields.state),
                  Expanded(child: fields.city),
                ],
              ),
              TextFormField(controller: street),
              fields.country,
            ],
          ),
        ),
      ),
    );
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Country'), greaterThan(top('State')));
    expect(top('State'), top('City'));
    expect(find.byIcon(Icons.public), findsOneWidget);
    expect(find.byIcon(Icons.place), findsNWidgets(2));

    await tester.enterText(find.byType(TextFormField), 'Main Street');
    form.currentState!.validate();
    await tester.pump();
    expect(top('Needed'), greaterThan(top('Country')));

    await choose(tester, 'Country', 'India');
    // The error moved on to the state, next to which there is a city.
    expect(top('Needed'), lessThan(top('Main Street')));
    await choose(tester, 'State', 'Goa');
    await choose(tester, 'City', 'Panaji');
    expect(find.text('Needed'), findsNothing);
    expect(form.currentState!.validate(), isTrue);
    expect(street.text, 'Main Street');
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaves out fields in a custom layout', (tester) async {
    await pump(
      tester,
      CSCPicker(
        showCities: false,
        layoutBuilder: (context, fields) =>
            Column(children: [fields.city, fields.country]),
      ),
    );
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('State'), findsNothing);
    expect(find.text('City'), findsNothing);
  });

  testWidgets('lists all cities without a state field (#65)', (tester) async {
    CscSelection? selection;
    await pump(
      tester,
      CSCPicker(showStates: false, onChanged: (v) => selection = v),
    );
    await choose(tester, 'Country', 'India');
    await choose(tester, 'City', 'Panaji');
    await settle(tester);
    expect(selection?.city?.name, 'Panaji');
    expect(selection?.state?.name, 'Goa');
  });

  testWidgets('clear buttons clear their field and what follows', (
    tester,
  ) async {
    final countries = <String>[];
    final key = GlobalKey<CSCPickerState>();
    await pump(
      tester,
      CSCPicker(
        key: key,
        currentCountry: 'IN',
        currentState: 'Goa',
        showClearButton: true,
        onCountryChanged: countries.add,
      ),
    );
    await tester.tap(find.byIcon(Icons.close).last);
    await tester.pump();
    expect(key.currentState!.controller.state, isNull);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(key.currentState!.controller.value.isEmpty, isTrue);
    expect(countries, ['']);
  });

  testWidgets('validates, saves and resets in a form (#22)', (tester) async {
    final form = GlobalKey<FormState>();
    CscSelection? saved;
    await pump(
      tester,
      Form(
        key: form,
        child: CSCPicker(
          currentCountry: 'IN',
          showCities: false,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: CSCPicker.required(message: 'Needed', city: false),
          onSaved: (v) => saved = v,
        ),
      ),
    );
    expect(find.text('Needed'), findsNothing);
    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Needed'), findsOneWidget);

    await choose(tester, 'State', 'Goa');
    expect(find.text('Needed'), findsNothing);
    expect(form.currentState!.validate(), isTrue);
    form.currentState!.save();
    expect(saved?.state?.name, 'Goa');

    form.currentState!.reset();
    await tester.pumpAndSettle();
    expect(find.text('India'), findsOneWidget);
    expect(find.text('Goa'), findsNothing);
    expect(find.text('Needed'), findsNothing);
  });

  testWidgets('an error goes away once it is fixed', (tester) async {
    final form = GlobalKey<FormState>();
    final controller = CscPickerController();
    addTearDown(controller.dispose);
    await pump(
      tester,
      Form(
        key: form,
        child: CSCPicker(
          controller: controller,
          validator: CSCPicker.required(message: 'Needed'),
        ),
      ),
    );
    form.currentState!.validate();
    await tester.pump();
    expect(find.text('Needed'), findsOneWidget);
    await tester.runAsync(
      () => controller.select(country: 'IN', state: 'Goa', city: 'Panaji'),
    );
    await tester.pump();
    expect(find.text('Needed'), findsNothing);
  });

  testWidgets('searches without accents and by code', (tester) async {
    await pump(tester, const CSCPicker());
    await tester.tap(find.text('Country'));
    await settle(tester);
    for (final (query, name) in [
      ('+971', 'United Arab Emirates'),
      ('curacao', 'Curaçao'),
      ('deutschland', 'Germany'),
    ]) {
      await tester.enterText(find.byType(TextField), query);
      await tester.pump();
      expect(find.widgetWithText(ListTile, name), findsOneWidget);
    }
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    expect(find.text('No results found'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'nepa');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Nepal'), findsOneWidget);
  });

  testWidgets('favorites come first, exclusions are left out', (tester) async {
    await pump(
      tester,
      const CSCPicker(
        favoriteCountries: [
          CscCountry.United_Arab_Emirates,
          CscCountry.Albania,
        ],
        excludeCountries: [CscCountry.Afghanistan, CscCountry.Albania],
      ),
    );
    await tester.tap(find.text('Country'));
    await settle(tester);
    final titles = tester
        .widgetList<ListTile>(find.byType(ListTile))
        .map((tile) => (tile.title! as Text).data)
        .take(2);
    expect(titles, ['United Arab Emirates', 'Aland Islands']);
    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets('shows localized names but reports English', (tester) async {
    CscSelection? selection;
    await pump(
      tester,
      CSCPicker(
        nameLocale: const Locale('de'),
        onChanged: (v) => selection = v,
      ),
    );
    await choose(tester, 'Country', 'Deutschland');
    expect(find.text('Deutschland'), findsOneWidget);
    expect(selection?.country?.name, 'Germany');
  });

  testWidgets('opens as a bottom sheet', (tester) async {
    await pump(tester, const CSCPicker(pickerMode: CscPickerMode.bottomSheet));
    await tester.tap(find.text('Country'));
    await settle(tester);
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.tap(find.text('Afghanistan'));
    await tester.pumpAndSettle();
    expect(find.text('Afghanistan'), findsOneWidget);
  });

  testWidgets('custom builders draw fields and items (#28)', (tester) async {
    await pump(
      tester,
      CSCPicker(
        fieldBuilder: (context, details) => TextButton(
          onPressed: details.open,
          child: Text('<${details.text ?? details.label}>'),
        ),
        itemBuilder: (context, item) => Text('* ${item.title}'),
      ),
    );
    await tester.tap(find.text('<Country>'));
    await settle(tester);
    await tester.tap(find.text('* Albania'));
    await tester.pumpAndSettle();
    expect(find.text('<Albania>'), findsOneWidget);
  });

  testWidgets('follows the dark theme (#33)', (tester) async {
    final dark = ThemeData(brightness: Brightness.dark);
    await pump(tester, const CSCPicker(), theme: dark);
    final ink = tester.widget<Ink>(find.byType(Ink).first);
    expect((ink.decoration! as BoxDecoration).color, dark.colorScheme.surface);
  });

  testWidgets('offers to try again when loading fails', (tester) async {
    final bundle = _BrokenBundle();
    await pump(tester, CSCPicker(repository: CscRepository(bundle: bundle)));
    await tester.tap(find.text('Country'));
    await settle(tester);
    expect(tester.takeException(), isFlutterError);
    bundle.broken = false;
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await settle(tester);
    expect(find.text('Afghanistan'), findsOneWidget);
  });

  testWidgets('can be removed while loading', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CSCPicker(
          repository: CscRepository(),
          defaultCountry: CscCountry.India,
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('is accessible', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, const CSCPicker(currentCountry: 'IN'));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Country')),
      matchesSemantics(
        label: 'Country',
        value: 'India',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });

  for (final brightness in Brightness.values) {
    for (final mode in CscPickerMode.values) {
      testWidgets('works in an unmigrated app: $brightness, $mode', (
        tester,
      ) async {
        await tester.pumpWidget(
          // ignore: deprecated_member_use
          legacy.MaterialApp(
            // ignore: deprecated_member_use
            theme: legacy.ThemeData(brightness: brightness),
            // ignore: deprecated_member_use
            home: legacy.Scaffold(body: CSCPicker(pickerMode: mode)),
          ),
        );
        await settle(tester);
        await choose(tester, 'Country', 'India');
        await choose(tester, 'State', 'Goa');
        expect(find.text('Goa'), findsOneWidget);
        expect(
          Theme.of(tester.element(find.text('Goa'))).brightness,
          brightness,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}

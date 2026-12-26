import 'dart:async';
import 'dart:convert';

import 'package:csc_picker/csc_picker.dart';
import 'package:csc_picker_map/csc_picker_map.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Draws nothing, so that tests stay offline.
class _NoTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwAD'
          'hgGAWjR9awAAAABJRU5ErkJggg==',
        ),
      );
}

class _Geocoder extends CscGeocoder {
  _Geocoder(this.answer);

  Future<CscPlace?> Function(LatLng point) answer;
  final asked = <LatLng>[];

  @override
  Future<CscPlace?> reverse(LatLng point) {
    asked.add(point);
    return answer(point);
  }
}

const _dubai = CscPlace(
  countryCode: 'AE',
  stateCodes: ['AE-DU'],
  cityNames: ['Dubai'],
  address: 'Sheikh Zayed Road, Dubai',
);

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  final tiles = CscMapTiles(
    urlTemplate: 'x',
    attribution: '© Test',
    tileProvider: _NoTiles(),
  );

  Future<List<CscMapResult?>> open(
    WidgetTester tester,
    _Geocoder geocoder, {
    CscPickerController? controller,
    LatLng? initialPoint,
    Future<LatLng?> Function()? onLocate,
  }) async {
    final results = <CscMapResult?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await showCscMapPicker(
                  context: context,
                  tiles: tiles,
                  geocoder: geocoder,
                  controller: controller,
                  initialPoint: initialPoint,
                  onLocate: onLocate,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
    return results;
  }

  bool canConfirm(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled;

  testWidgets('fills in the fields', (tester) async {
    final controller = CscPickerController();
    addTearDown(controller.dispose);
    final geocoder = _Geocoder((_) async => _dubai);
    final results = await open(
      tester,
      geocoder,
      controller: controller,
      initialPoint: const LatLng(25.2, 55.27),
    );
    expect(find.text('Dubai, Dubai, United Arab Emirates'), findsOneWidget);
    expect(find.text('© Test'), findsOneWidget);
    await tester.tap(find.text('Use this location'));
    await settle(tester);
    expect(controller.value.format(), 'Dubai, Dubai, United Arab Emirates');
    expect(results.single?.place.address, 'Sheikh Zayed Road, Dubai');
    expect(tester.takeException(), isNull);
  });

  testWidgets('changes nothing when closed', (tester) async {
    final controller = CscPickerController();
    addTearDown(controller.dispose);
    final results = await open(
      tester,
      _Geocoder((_) async => _dubai),
      controller: controller,
      initialPoint: const LatLng(25.2, 55.27),
    );
    await tester.tap(find.byIcon(Icons.close));
    await settle(tester);
    expect(results, [null]);
    expect(controller.value.isEmpty, isTrue);
  });

  testWidgets('waits for a place before asking', (tester) async {
    final geocoder = _Geocoder((_) async => _dubai);
    await open(tester, geocoder);
    expect(geocoder.asked, isEmpty);
    expect(find.text('Move the map to place the pin'), findsOneWidget);
    expect(canConfirm(tester), isFalse);
  });

  testWidgets('asks once, after the map stops', (tester) async {
    final geocoder = _Geocoder((_) async => _dubai);
    await open(tester, geocoder, initialPoint: const LatLng(25.2, 55.27));
    final before = geocoder.asked.length;
    final size = tester.getSize(find.byType(FlutterMap));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(FlutterMap)),
    );
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(const Offset(-25, 0));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(geocoder.asked.length, before);
    // The old address is gone while the pin is on its way.
    expect(canConfirm(tester), isFalse);
    expect(tester.getSize(find.byType(FlutterMap)), size);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(geocoder.asked.length, before + 1);
    expect(geocoder.asked.last.longitude, greaterThan(55.27));
    expect(canConfirm(tester), isTrue);
  });

  testWidgets('ignores an answer for an earlier position', (tester) async {
    final slow = Completer<CscPlace?>();
    final geocoder = _Geocoder((_) => slow.future);
    await open(
      tester,
      geocoder,
      initialPoint: const LatLng(25.2, 55.27),
      onLocate: () async => const LatLng(15.5, 73.8),
    );
    geocoder.answer = (_) async => const CscPlace(
      countryCode: 'IN',
      stateCodes: ['IN-GA'],
      cityNames: ['Panaji'],
    );
    await tester.tap(find.byIcon(Icons.my_location));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text('Panaji, Goa, India'), findsOneWidget);
    slow.complete(_dubai);
    await settle(tester);
    expect(find.text('Panaji, Goa, India'), findsOneWidget);
  });

  testWidgets('says when there is no address, or no answer', (tester) async {
    final geocoder = _Geocoder((_) async => null);
    await open(tester, geocoder, initialPoint: const LatLng(0, -30));
    expect(find.text('There is no address here'), findsOneWidget);
    expect(canConfirm(tester), isFalse);
    await tester.tap(find.byIcon(Icons.close));
    await settle(tester);

    geocoder.answer = (_) async => throw const CscGeocoderException('down');
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(find.text('The address could not be loaded'), findsOneWidget);
    geocoder.answer = (_) async => _dubai;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(canConfirm(tester), isTrue);
  });
}

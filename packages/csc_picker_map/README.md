# csc_picker_map

Lets people pick a place on a map with a pin, and fills in the country, state
and city fields of [csc_picker](https://pub.dev/packages/csc_picker).

| Pick a place | Fields filled in |
| :-: | :-: |
| <img src="https://raw.githubusercontent.com/altafc22/csc_picker_map/main/screenshot/map.png" width="240" alt="Map of Dubai with a pin in the middle and the address below"> | <img src="https://raw.githubusercontent.com/altafc22/csc_picker_map/main/screenshot/filled.png" width="240" alt="Address form with country, state, city and street filled in"> |

It is a package of its own so that apps without a map do not carry one.

## Usage

```sh
flutter pub add csc_picker csc_picker_map
```

```dart
final controller = CscPickerController();

CSCPicker(controller: controller);

final result = await showCscMapPicker(
  context: context,
  controller: controller, // its fields are filled in
  tiles: const CscMapTiles.mapTiler(apiKey: 'your key'),
  geocoder: const MapTilerGeocoder(apiKey: 'your key'),
);
print(result?.point); // latitude and longitude
print(result?.place.street);
```

The user can still correct the fields afterwards. Keep that possible: map
services do not know every place, and spell some differently.

To put the map in a layout of your own, use the `CscMapPicker` widget.

## Map and address providers

| | Map | Addresses | API key |
| --- | --- | --- | --- |
| [MapTiler](https://www.maptiler.com/cloud/) | `CscMapTiles.mapTiler` | `MapTilerGeocoder` | Yes |
| [OpenStreetMap](https://www.openstreetmap.org/) | `CscMapTiles.openStreetMap` | `NominatimGeocoder` | No |
| Another | `CscMapTiles(...)` | Extend `CscGeocoder` | |

**The OpenStreetMap servers are for trying things out and for small apps.**
Their address service allows one request per second for *all* users of your app
together, and access can be withdrawn. Read the rules for
[maps](https://operations.osmfoundation.org/policies/tiles/) and
[addresses](https://operations.osmfoundation.org/policies/nominatim/) before
you publish with them.

**Restrict your API key** to your app in the account of the provider. A key
inside a published app can always be read by others.

**Google Maps** is not included. Google only allows its addresses on a map of
its own, which this package does not use.

## The position of the device

Pass `onLocate` to show a button for it. This package leaves the permission to
you, for example with [geolocator](https://pub.dev/packages/geolocator):

```dart
onLocate: () async {
  final position = await Geolocator.getCurrentPosition();
  return LatLng(position.latitude, position.longitude);
},
```

## Setup

Android apps need internet access in `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

macOS apps need the `com.apple.security.network.client` entitlement.

## How places are matched

The country and state are matched by ISO code where the service gives one, and
otherwise by name. City names may differ a little. A city that is not in the
data of csc_picker is kept as the service spelled it. If your `CSCPicker` has
a `stateLevel`, pass the same one here.

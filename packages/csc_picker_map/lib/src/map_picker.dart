import 'dart:async';

import 'package:csc_picker/csc_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'geocoder.dart';
import 'match.dart';
import 'place.dart';
import 'tiles.dart';

/// The place the user chose.
@immutable
class CscMapResult {
  /// Creates the result.
  const CscMapResult({
    required this.point,
    required this.place,
    required this.selection,
  });

  /// The position of the pin.
  final LatLng point;

  /// The address there, with street and postal code where known.
  final CscPlace place;

  /// The country, state and city, as `csc_picker` uses them.
  final CscSelection selection;
}

/// Texts of the map picker.
@immutable
class CscMapTexts {
  /// Creates the texts, in English by default.
  const CscMapTexts({
    this.title = 'Choose a location',
    this.hint = 'Move the map to place the pin',
    this.searching = 'Finding the address…',
    this.notFound = 'There is no address here',
    this.failed = 'The address could not be loaded',
    this.retry = 'Try again',
    this.confirm = 'Use this location',
    this.close = 'Close',
    this.locate = 'My location',
  });

  /// Heading of the page.
  final String title;

  /// Shown before the map has been moved.
  final String hint;

  /// Shown while the address is looked up.
  final String searching;

  /// Shown where there is no address, such as at sea.
  final String notFound;

  /// Shown when the service does not answer.
  final String failed;

  /// Button to look up the address again.
  final String retry;

  /// Button to finish.
  final String confirm;

  /// Label of the button that closes the page.
  final String close;

  /// Label of the button that goes to the position of the device.
  final String locate;
}

/// Opens a map on a page of its own, and returns the place the user chose, or
/// null if they closed it.
///
/// With a [controller] the fields of its `CSCPicker` are filled in as well.
///
/// ```dart
/// await showCscMapPicker(
///   context: context,
///   controller: controller,
///   tiles: const CscMapTiles.mapTiler(apiKey: key),
///   geocoder: const MapTilerGeocoder(apiKey: key),
/// );
/// ```
Future<CscMapResult?> showCscMapPicker({
  required BuildContext context,
  required CscMapTiles tiles,
  required CscGeocoder geocoder,
  CscPickerController? controller,
  LatLng? initialPoint,
  CscStateLevel stateLevel = CscStateLevel.automatic,
  Future<LatLng?> Function()? onLocate,
  CscMapTexts texts = const CscMapTexts(),
}) async {
  final theme = Theme.of(context);
  final result = await Navigator.of(context).push<CscMapResult>(
    PageRouteBuilder(
      fullscreenDialog: true,
      transitionsBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (context, _, _) => Theme(
        data: theme,
        child: Material(
          color: theme.colorScheme.surface,
          child: CscMapPicker(
            tiles: tiles,
            geocoder: geocoder,
            repository: controller?.repository,
            initialPoint: initialPoint,
            stateLevel: stateLevel,
            onLocate: onLocate,
            texts: texts,
            onClose: () => Navigator.of(context).pop(),
            onPicked: (result) => Navigator.of(context).pop(result),
          ),
        ),
      ),
    ),
  );
  if (result != null) controller?.value = result.selection;
  return result;
}

/// A map with a pin in the middle, and the address it points at.
///
/// `showCscMapPicker` opens this on a page. Use it directly to put the map in
/// a layout of your own, where it fills the space it is given.
class CscMapPicker extends StatefulWidget {
  /// Creates the picker.
  const CscMapPicker({
    super.key,
    required this.tiles,
    required this.geocoder,
    required this.onPicked,
    this.onClose,
    this.repository,
    this.initialPoint,
    this.initialZoom = 14,
    this.stateLevel = CscStateLevel.automatic,
    this.onLocate,
    this.texts = const CscMapTexts(),
  });

  /// The picture of the map.
  final CscMapTiles tiles;

  /// Finds the address under the pin.
  final CscGeocoder geocoder;

  /// Called when the user confirms the place.
  final ValueChanged<CscMapResult> onPicked;

  /// Shows a header with a button that calls this.
  final VoidCallback? onClose;

  /// The data to find the country, state and city in.
  final CscRepository? repository;

  /// Where the pin starts. The whole world is shown when null.
  final LatLng? initialPoint;

  /// How far to zoom in on [initialPoint].
  final double initialZoom;

  /// The `stateLevel` of the `CSCPicker` this is for.
  final CscStateLevel stateLevel;

  /// Returns the position of the device, and shows a button for it.
  ///
  /// Left to the app, so that this package does not ask for permissions. The
  /// `geolocator` package can do it.
  final Future<LatLng?> Function()? onLocate;

  /// Texts to show.
  final CscMapTexts texts;

  @override
  State<CscMapPicker> createState() => _CscMapPickerState();
}

class _CscMapPickerState extends State<CscMapPicker> {
  final _map = MapController();
  Timer? _settle;
  int _request = 0;
  LatLng? _point;
  CscMapResult? _result;
  bool _searching = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialPoint case final point?) unawaited(_lookUp(point));
  }

  @override
  void dispose() {
    _settle?.cancel();
    _map.dispose();
    super.dispose();
  }

  void _onMoved(LatLng center) {
    if (center == _point) return;
    // Forget the old address at once, so that it cannot be confirmed for the
    // new position, and wait for the map to stop before asking for the next.
    _request++;
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 600), () => _lookUp(center));
    setState(() {
      _point = center;
      _result = null;
      _failed = false;
      _searching = true;
    });
  }

  Future<void> _lookUp(LatLng center) async {
    // Panning around the world goes past 180 degrees.
    final point = LatLng(
      center.latitude.clamp(-90, 90),
      (center.longitude + 180) % 360 - 180,
    );
    final request = ++_request;
    setState(() {
      _point = center;
      _result = null;
      _failed = false;
      _searching = true;
    });
    CscMapResult? result;
    var failed = false;
    try {
      final place = await widget.geocoder.reverse(point);
      final selection = place == null
          ? null
          : await matchCscPlace(
              place,
              repository: widget.repository,
              stateLevel: widget.stateLevel,
            );
      if (place != null && selection != null) {
        result = CscMapResult(point: point, place: place, selection: selection);
      }
    } on Exception catch (error) {
      failed = true;
      debugPrint('csc_picker_map: $error');
    }
    if (!mounted || request != _request) return;
    setState(() {
      _result = result;
      _failed = failed;
      _searching = false;
    });
  }

  Future<void> _locate() async {
    final LatLng? point;
    try {
      point = await widget.onLocate!();
    } on Exception catch (error) {
      debugPrint('csc_picker_map: $error');
      return;
    }
    if (point == null || !mounted) return;
    _map.move(point, widget.initialZoom);
    _onMoved(point);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (widget.onClose != null) _buildHeader(context),
        Expanded(child: _buildMap(context)),
        _buildPanel(context),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 16, 4),
        child: Row(
          children: [
            IconButton(
              onPressed: widget.onClose,
              icon: Icon(Icons.close, semanticLabel: widget.texts.close),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  widget.texts.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMap(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tiles = widget.tiles;
    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: widget.initialPoint ?? const LatLng(20, 20),
            initialZoom: widget.initialPoint == null ? 2 : widget.initialZoom,
            minZoom: 1,
            maxZoom: tiles.maxZoom.toDouble(),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onTap: (_, point) {
              _map.move(point, _map.camera.zoom);
              _onMoved(point);
            },
            onPositionChanged: (camera, hasGesture) {
              if (hasGesture) _onMoved(camera.center);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: tiles.urlTemplate,
              userAgentPackageName: tiles.userAgentPackageName,
              maxNativeZoom: tiles.maxZoom,
              tileProvider: tiles.tileProvider,
            ),
          ],
        ),
        // The tip of the pin is at the bottom of the icon.
        IgnorePointer(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 44),
              child: Icon(
                Icons.location_on,
                size: 48,
                color: colors.primary,
                shadows: const [Shadow(blurRadius: 6, color: Colors.black38)],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          end: 0,
          bottom: 0,
          child: ColoredBox(
            color: const Color(0xCCFFFFFF),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                tiles.attribution,
                style: const TextStyle(fontSize: 11, color: Color(0xFF333333)),
              ),
            ),
          ),
        ),
        if (widget.onLocate != null)
          PositionedDirectional(
            end: 12,
            bottom: 32,
            child: IconButton.filledTonal(
              onPressed: _locate,
              icon: Icon(Icons.my_location, semanticLabel: widget.texts.locate),
            ),
          ),
      ],
    );
  }

  Widget _buildPanel(BuildContext context) {
    final theme = Theme.of(context);
    final texts = widget.texts;
    final result = _result;
    final (title, detail) = switch ((_searching, _failed, result, _point)) {
      (true, _, _, _) => (texts.searching, ''),
      (_, true, _, _) => (texts.failed, ''),
      (_, _, final CscMapResult result, _) => (
        result.selection.format(),
        result.place.address,
      ),
      (_, _, _, null) => (texts.hint, ''),
      _ => (texts.notFound, ''),
    };
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(title, style: theme.textTheme.titleMedium),
              ),
              Stack(
                children: [
                  // Always two lines high, so that the map does not jump.
                  ExcludeSemantics(
                    child: Text('\n', style: theme.textTheme.bodySmall),
                  ),
                  Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_failed)
                FilledButton.tonal(
                  onPressed: () => _lookUp(_point!),
                  child: Text(texts.retry),
                )
              else
                FilledButton(
                  onPressed: result == null
                      ? null
                      : () => widget.onPicked(result),
                  child: Text(texts.confirm),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

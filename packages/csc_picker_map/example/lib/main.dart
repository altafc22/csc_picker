import 'package:csc_picker/csc_picker.dart';
import 'package:csc_picker_map/csc_picker_map.dart';
import 'package:material_ui/material_ui.dart';

const _key = String.fromEnvironment('MAPTILER_KEY');
const _app = 'com.altafrazzaque.csc_picker_map_example';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'csc_picker_map',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const AddressPage(),
    );
  }
}

class AddressPage extends StatefulWidget {
  const AddressPage({super.key});

  @override
  State<AddressPage> createState() => _AddressPageState();
}

class _AddressPageState extends State<AddressPage> {
  final _controller = CscPickerController();
  final _street = TextEditingController();
  final CscGeocoder _geocoder = _key.isEmpty
      ? NominatimGeocoder(userAgent: _app)
      : const MapTilerGeocoder(apiKey: _key);
  LatLng? _point;

  @override
  void dispose() {
    _controller.dispose();
    _street.dispose();
    super.dispose();
  }

  Future<void> _openMap() async {
    final result = await showCscMapPicker(
      context: context,
      controller: _controller,
      geocoder: _geocoder,
      tiles: _key.isEmpty
          ? const CscMapTiles.openStreetMap(userAgentPackageName: _app)
          : const CscMapTiles.mapTiler(apiKey: _key),
      initialPoint: _point ?? const LatLng(25.1972, 55.2744),
    );
    if (result == null || !mounted) return;
    _street.text = result.place.street ?? '';
    setState(() => _point = result.point);
  }

  @override
  Widget build(BuildContext context) {
    const decoration = InputDecoration(border: OutlineInputBorder());
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery address')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          OutlinedButton.icon(
            onPressed: _openMap,
            icon: const Icon(Icons.map_outlined),
            label: const Text('Choose on the map'),
          ),
          const SizedBox(height: 16),
          CSCPicker(
            controller: _controller,
            layout: Layout.vertical,
            spacing: 14,
            inputDecoration: decoration,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _street,
            decoration: decoration.copyWith(labelText: 'Street'),
          ),
        ],
      ),
    );
  }
}

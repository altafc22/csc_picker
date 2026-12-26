import 'package:csc_picker/csc_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'custom_form.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  bool _dark = false;

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness brightness) => ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.teal,
        brightness: brightness,
      ),
    );
    return MaterialApp(
      title: 'csc_picker',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
      home: AddressPage(
        dark: _dark,
        onDarkChanged: (value) => setState(() => _dark = value),
      ),
    );
  }
}

class AddressPage extends StatefulWidget {
  const AddressPage({
    super.key,
    required this.dark,
    required this.onDarkChanged,
  });

  final bool dark;
  final ValueChanged<bool> onDarkChanged;

  @override
  State<AddressPage> createState() => _AddressPageState();
}

class _AddressPageState extends State<AddressPage> {
  final _form = GlobalKey<FormState>();
  final _controller = CscPickerController();
  bool _vertical = true;
  bool _sheet = false;
  bool _arabic = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved: ${_controller.value.format()}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('csc_picker'),
        actions: [
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (context) => const CustomFormPage(),
              ),
            ),
            child: const Text('Custom form'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Where do you live?', style: text.titleLarge),
              const SizedBox(height: 16),
              Form(
                key: _form,
                child: CSCPicker(
                  controller: _controller,
                  layout: _vertical ? Layout.vertical : Layout.horizontal,
                  pickerMode: _sheet
                      ? CscPickerMode.bottomSheet
                      : CscPickerMode.dialog,
                  nameLocale: _arabic ? const Locale('ar') : null,
                  showClearButton: true,
                  favoriteCountries: const [
                    CscCountry.United_Arab_Emirates,
                    CscCountry.India,
                  ],
                  validator: CSCPicker.required(
                    message: 'Please choose your country, state and city',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                spacing: 12,
                children: [
                  FilledButton(onPressed: _submit, child: const Text('Save')),
                  OutlinedButton(
                    onPressed: () => _controller.select(
                      country: 'AE',
                      state: 'Abu Dhabi',
                      city: 'Ghayathi',
                    ),
                    child: const Text('Fill in'),
                  ),
                  TextButton(
                    onPressed: () => _form.currentState!.reset(),
                    child: const Text('Reset'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => _Details(_controller.value),
              ),
              const Divider(height: 32),
              SwitchListTile(
                title: const Text('Vertical layout'),
                value: _vertical,
                onChanged: (value) => setState(() => _vertical = value),
              ),
              SwitchListTile(
                title: const Text('Open as bottom sheet'),
                value: _sheet,
                onChanged: (value) => setState(() => _sheet = value),
              ),
              SwitchListTile(
                title: const Text('Arabic names'),
                value: _arabic,
                onChanged: (value) => setState(() => _arabic = value),
              ),
              SwitchListTile(
                title: const Text('Dark mode'),
                value: widget.dark,
                onChanged: widget.onDarkChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The reference data that comes with a selection.
class _Details extends StatelessWidget {
  const _Details(this.selection);

  final CscSelection selection;

  @override
  Widget build(BuildContext context) {
    final country = selection.country;
    if (country == null) return const SizedBox.shrink();
    final state = selection.state?.code ?? '';
    return Text(
      [
        country.iso2,
        '+${country.phoneCode}',
        country.currency,
        if (state.isNotEmpty) state,
      ].join('  ·  '),
      style: Theme.of(context).textTheme.bodySmall,
    );
  }
}

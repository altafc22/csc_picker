import 'package:csc_picker/csc_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Shows how to place the fields among the other inputs of a form, and how to
/// give all of them the same look.
class CustomFormPage extends StatefulWidget {
  const CustomFormPage({super.key});

  @override
  State<CustomFormPage> createState() => _CustomFormPageState();
}

class _CustomFormPageState extends State<CustomFormPage> {
  final _form = GlobalKey<FormState>();

  InputDecoration _decoration(IconData icon, [String? label]) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        border: UnderlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      );

  String? _required(String? text) =>
      text == null || text.trim().isEmpty ? 'Required' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery address')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                CSCPicker(
                  pickerMode: CscPickerMode.bottomSheet,
                  validator: CSCPicker.required(message: 'Required'),
                  inputDecorationBuilder: (field) =>
                      _decoration(switch (field) {
                        CscField.country => Icons.public,
                        CscField.state => Icons.map_outlined,
                        CscField.city => Icons.location_city,
                      }),
                  layoutBuilder: (context, fields) => Column(
                    spacing: 14,
                    children: [
                      TextFormField(
                        decoration: _decoration(Icons.person_outline, 'Name'),
                        validator: _required,
                      ),
                      fields.country,
                      TextFormField(
                        decoration: _decoration(Icons.home_outlined, 'Street'),
                        validator: _required,
                      ),
                      fields.state,
                      Row(
                        spacing: 14,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: fields.city),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              decoration: _decoration(Icons.tag, 'ZIP'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => _form.currentState!.validate(),
                  child: const Text('Continue'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

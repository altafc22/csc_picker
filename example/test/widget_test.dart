import 'package:example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('asks for a selection before saving', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(
      find.text('Please choose your country, state and city'),
      findsOneWidget,
    );
  });
}

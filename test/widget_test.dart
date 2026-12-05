import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sos/screens/register_screen.dart';

void main() {
  testWidgets('shows the patient registration screen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: RegisterScreen(onSaved: (_) async {})),
    );

    expect(find.text('Set up your profile'), findsOneWidget);
    expect(find.text('Patient information'), findsOneWidget);
  });
}

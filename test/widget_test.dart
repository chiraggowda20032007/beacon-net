import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sos/main.dart';

void main() {
  testWidgets('shows Firebase initialization status and project ID', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: FirebaseStatusScreen(projectId: 'test-project-id'),
      ),
    );

    expect(find.text('beacon-net'), findsOneWidget);
    expect(find.text('Firebase initialized'), findsOneWidget);
    expect(find.text('Project: test-project-id'), findsOneWidget);
  });
}

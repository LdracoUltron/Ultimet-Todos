import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('Renders neon todo shell', (WidgetTester tester) async {
    await tester.pumpWidget(const UltimetTodosApp());
    await tester.pump(const Duration(milliseconds: 1200));

    expect(find.text('ULTIMET\nTODOS'), findsOneWidget);
    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('Habits'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}

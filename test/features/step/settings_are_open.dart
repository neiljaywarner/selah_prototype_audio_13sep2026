import 'package:flutter_test/flutter_test.dart';

/// Usage: settings are open
Future<void> settingsAreOpen(WidgetTester tester) async {
  expect(find.text('Meditation Settings'), findsOneWidget);
}

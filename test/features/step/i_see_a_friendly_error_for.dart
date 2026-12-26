import 'package:flutter_test/flutter_test.dart';

/// Usage: I see a friendly error for {'1 Cor 13:7-4'}
Future<void> iSeeAFriendlyErrorFor(
  WidgetTester tester,
  String reference,
) async {
  expect(find.textContaining("Couldn't open that link"), findsWidgets);
  expect(find.textContaining('not a Bible passage'), findsWidgets);
  expect(find.textContaining(reference), findsWidgets);
  expect(find.textContaining('Love is patient'), findsNothing);
}

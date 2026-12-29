import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: passage search is available
Future<void> passageSearchIsAvailable(WidgetTester tester) async {
  expect(find.byKey(const Key('passage_search_field')), findsOneWidget);
}

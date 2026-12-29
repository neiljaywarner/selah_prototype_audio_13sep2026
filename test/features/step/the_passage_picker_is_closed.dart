import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: the passage picker is closed
Future<void> thePassagePickerIsClosed(WidgetTester tester) async {
  expect(find.byKey(const Key('passage_picker_sheet')), findsNothing);
  expect(find.byKey(const Key('passage_search_field')), findsNothing);
}

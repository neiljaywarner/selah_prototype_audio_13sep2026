import 'package:flutter_test/flutter_test.dart';

import 'open_passage_picker.dart';

/// Usage: I open the passage picker
Future<void> iOpenThePassagePicker(WidgetTester tester) async {
  await openPassagePicker(tester);
}

import 'package:flutter_test/flutter_test.dart';

import 'share_passage_harness.dart';

/// Usage: the narrator load will fail
Future<void> theNarratorLoadWillFail(WidgetTester tester) async {
  SharePassageWorld.narratorLoadShouldFail = true;
}

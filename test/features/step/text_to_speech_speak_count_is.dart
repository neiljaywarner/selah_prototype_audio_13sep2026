import 'package:flutter_test/flutter_test.dart';

import 'share_passage_harness.dart';

/// Usage: text to speech speak count is {0}
Future<void> textToSpeechSpeakCountIs(WidgetTester tester, int count) async {
  expect(SharePassageWorld.ttsSpeakCalls, count);
}

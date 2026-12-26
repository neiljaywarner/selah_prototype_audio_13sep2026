import 'package:flutter_test/flutter_test.dart';

import 'share_passage_harness.dart';

/// Usage: the narrator player stopped
Future<void> theNarratorPlayerStopped(WidgetTester tester) async {
  final calls = SharePassageWorld.narratorPlayerCalls;
  expect(
    calls.contains('stop') || calls.contains('disposePlayer'),
    isTrue,
    reason:
        'Switching passages should stop the previous narrator clip. Calls: $calls',
  );
  expect(SharePassageWorld.narratorPlaying, isFalse);
}

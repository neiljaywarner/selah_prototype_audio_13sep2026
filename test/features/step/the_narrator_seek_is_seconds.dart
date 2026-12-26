import 'package:flutter_test/flutter_test.dart';

import 'share_passage_harness.dart';

/// Usage: the narrator seek is {4} seconds
Future<void> theNarratorSeekIsSeconds(WidgetTester tester, int seconds) async {
  expect(
    SharePassageWorld.narratorPlayerCalls,
    contains('seek'),
    reason:
        'Seek should reach the narrator player. Calls: ${SharePassageWorld.narratorPlayerCalls}',
  );
  expect(SharePassageWorld.lastSeekMicros, isNotNull);
  final soughtMs = (SharePassageWorld.lastSeekMicros! / 1000).round();
  expect(soughtMs, seconds * 1000);
}

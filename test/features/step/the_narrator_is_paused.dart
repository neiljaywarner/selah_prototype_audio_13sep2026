import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/chapter_player_screen.dart';

import 'share_passage_harness.dart';

/// Usage: the narrator is paused
Future<void> theNarratorIsPaused(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump();
    if (SharePassageWorld.narratorPlayerCalls.contains('pause')) break;
  }
  expect(
    SharePassageWorld.narratorPlayerCalls,
    contains('pause'),
    reason:
        'Pause should ask the narrator player to pause. Calls: ${SharePassageWorld.narratorPlayerCalls}',
  );
  final state = ProviderScope.containerOf(
    tester.element(find.byType(ChapterPlayerScreen)),
  ).read(chapterPlayerProvider);
  expect(state.isPlaying, isFalse);
  expect(find.byIcon(Icons.play_arrow_rounded), findsWidgets);
  expect(SharePassageWorld.ttsSpeakCalls, 0);
}

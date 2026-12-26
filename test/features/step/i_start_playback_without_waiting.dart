import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/chapter_player_screen.dart';

/// Usage: I start playback without waiting
///
/// just_audio play() completes only when playback ends, so this taps play and
/// pumps until loading settles or a read-aloud prompt appears.
Future<void> iStartPlaybackWithoutWaiting(WidgetTester tester) async {
  final play = find.byKey(const Key('play_passage_button'));
  expect(play, findsOneWidget);
  await tester.ensureVisible(play);
  await tester.tap(play);
  await tester.pump();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(ChapterPlayerScreen)),
  );
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    final state = container.read(chapterPlayerProvider);
    if (state.readAloudPrompt || (!state.isLoading && i > 2)) break;
  }
}

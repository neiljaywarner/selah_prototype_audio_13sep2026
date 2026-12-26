import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/chapter_player_screen.dart';

import 'share_passage_harness.dart';

/// Usage: the bundled narrator is ready
Future<void> theBundledNarratorIsReady(WidgetTester tester) async {
  final state = ProviderScope.containerOf(
    tester.element(find.byType(ChapterPlayerScreen)),
  ).read(chapterPlayerProvider);
  expect(state.isOffline, isTrue);
  expect(state.currentChapter.audioStreamUrl, startsWith('assets/audio/'));
  expect(SharePassageWorld.loadedNarratorSource, contains('MAT_11'));
  expect(state.isPlaying, isFalse);
}

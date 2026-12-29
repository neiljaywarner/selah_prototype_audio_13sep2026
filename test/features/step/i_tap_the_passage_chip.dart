import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/chapter_player_screen.dart';

import 'passage_chip_selection.dart';
import 'share_passage_harness.dart';

/// Usage: I tap the passage chip {'Matt 11:28–30'}
Future<void> iTapThePassageChip(WidgetTester tester, String label) async {
  await revealPassageChip(tester, label);
  final chip = find.byKey(Key('preset_chip_$label'));
  expect(chip, findsOneWidget, reason: 'Passage chip "$label" should be on screen');
  await tester.tap(chip);
  await tester.pump();
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    final state = ProviderScope.containerOf(tester.element(find.byType(ChapterPlayerScreen)))
        .read(chapterPlayerProvider);
    if (!state.isLoading) break;
  }
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    await tester.pump();
    if (SharePassageWorld.narratorPlayerCalls.contains('play')) break;
  }
}

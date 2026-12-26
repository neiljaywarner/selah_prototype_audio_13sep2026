import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/chapter_player_screen.dart';

String _normalizeHeading(String value) => value
    .replaceAll(RegExp(r'[–—−]'), '-')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Usage: I tap the passage chip {'Matt 11:28–30'}
Future<void> iTapThePassageChip(WidgetTester tester, String label) async {
  final chip = find.byWidgetPredicate((widget) {
    if (widget is! Text || widget.data != label) return false;
    return widget.style?.fontSize == 12;
  });
  expect(
    chip,
    findsOneWidget,
    reason: 'Passage chip "$label" should be on screen',
  );
  await tester.ensureVisible(chip);
  await tester.pump();
  final inkWell = find.ancestor(of: chip, matching: find.byType(InkWell));
  await tester.tap(inkWell.evaluate().isEmpty ? chip : inkWell.first);
  await tester.pump();
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    final state = ProviderScope.containerOf(
      tester.element(find.byType(ChapterPlayerScreen)),
    ).read(chapterPlayerProvider);
    final heading =
        state.currentChapter.displayTitle ?? state.currentChapter.reference;
    if (!state.isLoading &&
        _normalizeHeading(heading) == _normalizeHeading(label)) {
      break;
    }
  }
}

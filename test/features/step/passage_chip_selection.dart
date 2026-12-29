import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/chapter_player_screen.dart';

import 'open_passage_picker.dart';

/// Indigo fill used when a passage chip is the loaded passage.
const Color passageChipSelectedColor = Color(0xFF6366F1);

/// Dark fill used when a passage chip is not the loaded passage.
const Color passageChipIdleColor = Color(0xFF1E1B4B);

bool passageChipLooksSelected(WidgetTester tester, String label) {
  final decoration = _chipDecoration(tester, label);
  return decoration.color == passageChipSelectedColor;
}

String passageChipSelectionReason(
  WidgetTester tester,
  String label, {
  required bool expectedSelected,
}) {
  final state = ProviderScope.containerOf(tester.element(find.byType(ChapterPlayerScreen)))
      .read(chapterPlayerProvider);
  final chapter = state.currentChapter;
  final color = _chipDecoration(tester, label).color;
  return 'Chip "$label" color=$color, expected selected=$expectedSelected. '
      'Loaded reference="${chapter.reference}" displayTitle="${chapter.displayTitle}".';
}

/// Scrolls the curated chip row until [label] is built and its center is on screen.
Future<void> revealPassageChip(WidgetTester tester, String label) async {
  await openPassagePicker(tester);
  final chip = find.byKey(Key('preset_chip_$label'));
  final row = find.byKey(const Key('passage_chip_row'));

  bool chipCenterOnScreen() {
    if (chip.evaluate().isEmpty) return false;
    final box = tester.renderObject<RenderBox>(chip);
    if (!box.hasSize) return false;
    final center = box.localToGlobal(box.size.center(Offset.zero));
    final view = tester.view.physicalSize / tester.view.devicePixelRatio;
    return center.dx >= 8 &&
        center.dx <= view.width - 8 &&
        center.dy >= 8 &&
        center.dy <= view.height - 8;
  }

  if (chip.evaluate().isNotEmpty) {
    await tester.ensureVisible(chip);
    await tester.pump();
  } else if (row.evaluate().isNotEmpty) {
    for (final step in const [Offset(0, -140), Offset(0, 140)]) {
      for (var i = 0; i < 16 && !chipCenterOnScreen(); i++) {
        await tester.drag(row, step);
        await tester.pump();
      }
    }
    if (chip.evaluate().isNotEmpty) {
      await tester.ensureVisible(chip);
      await tester.pump();
    }
  }
}

BoxDecoration _chipDecoration(WidgetTester tester, String label) {
  final chip = find.byKey(Key('preset_chip_$label'));
  expect(chip, findsOneWidget, reason: 'Passage chip "$label" should be on screen');
  final containers = find.descendant(of: chip, matching: find.byType(AnimatedContainer));
  expect(containers, findsWidgets);
  for (final element in containers.evaluate()) {
    final decoration = (element.widget as AnimatedContainer).decoration;
    if (decoration is BoxDecoration &&
        (decoration.color == passageChipSelectedColor ||
            decoration.color == passageChipIdleColor)) {
      return decoration;
    }
  }
  fail('No passage-chip decoration found for "$label"');
}

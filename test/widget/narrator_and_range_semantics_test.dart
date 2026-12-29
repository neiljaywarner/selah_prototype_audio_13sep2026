import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/app.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/accessibility/passage_a11y_label.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/audio_mode.dart';

void main() {
  final emojiPattern = RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}]', unicode: true);

  group('AudioModeX.semanticsLabel', () {
    test('drops decorative emojis for screen readers', () {
      expect(AudioMode.narrator.semanticsLabel, 'Human Narrator');
      expect(AudioMode.tts.semanticsLabel, 'Text-to-Speech');
      expect(emojiPattern.hasMatch(AudioMode.narrator.semanticsLabel), isFalse);
      expect(emojiPattern.hasMatch(AudioMode.tts.semanticsLabel), isFalse);
    });
  });

  group('spokenPassageLabel', () {
    test('replaces verse-range dashes with "to" and strips emojis', () {
      expect(spokenPassageLabel('1 Cor 13:4–7'), '1 Cor 13:4 to 7');
      expect(spokenPassageLabel('1 Cor 13:4-7'), '1 Cor 13:4 to 7');
      expect(spokenPassageLabel('Psalm 23'), 'Psalm 23');
      expect(spokenPassageLabel('🌱 Popular'), 'Popular');
      expect(spokenPassageLabel('🌿 Curated'), 'Curated');
      expect(spokenPassageLabel('🕊️ The 77 (37)'), 'The 77 (37)');
      expect(spokenPassageLabel('1 Peter 5:7–9'), '1 Peter 5:7 to 9');
    });
  });

  testWidgets('Selah player exposes clean narrator and range semantics', (
    WidgetTester tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: SelahApp()));
      await tester.pumpAndSettle();

      // Visual text still exists for sighted users and existing text finders.
      expect(find.textContaining('Human Narrator'), findsOneWidget);

      // Semantics node for the narrator badge has no emoji.
      final narratorSemantics = tester.getSemantics(find.byKey(const Key('audio_mode_badge')));
      expect(narratorSemantics.label, 'Human Narrator');
      expect(emojiPattern.hasMatch(narratorSemantics.label), isFalse);

      await tester.tap(find.byKey(const Key('open_passage_picker')));
      await tester.pumpAndSettle();

      // Curated preset chip with en dash announces natural "to" phrasing.
      final corChip = find.byKey(const Key('preset_chip_1 Cor 13:4–7'));
      expect(corChip, findsOneWidget);
      final chipSemantics = tester.getSemantics(corChip);
      expect(chipSemantics.label, '1 Cor 13:4 to 7');
      expect(chipSemantics.label, isNot(contains('–')));

      // No semantics node inside the narrator badge or preset chips contains
      // microphone/speech/seedling decorative emojis.
      expect(find.bySemanticsLabel(RegExp(r'🎙|🗣️|🌱')), findsNothing);
    } finally {
      handle.dispose();
    }
  });
}

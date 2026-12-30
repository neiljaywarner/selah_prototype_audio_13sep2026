import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/scripture_topic.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/widgets/my_passages_sheet.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/widgets/topic_tab_bar.dart';

void main() {
  testWidgets('TopicTabBar keeps >=44dp chips, selection semantics, and zero overflow at 2.0x', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final topic = kDefaultMeditationTopics.first;
      final chapter = topic.chapters.first;
      var topicTaps = 0;
      var chapterTaps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 800),
                textScaler: TextScaler.linear(2.0),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TopicTabBar(
                  topics: kDefaultMeditationTopics,
                  selectedTopic: topic,
                  onTopicSelected: (_) => topicTaps++,
                  onChapterSelected: (_) => chapterTaps++,
                  activeReference: chapter.reference,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final topicFinder = find.text('${topic.iconEmoji} ${topic.title}');
      final topicSize = tester.getSize(
        find.ancestor(of: topicFinder, matching: find.byType(InkWell)).first,
      );
      expect(topicSize.height, greaterThanOrEqualTo(44));

      final chapterNode = tester.getSemantics(find.text(chapter.reference));
      expect(chapterNode.flagsCollection.isButton, isTrue);
      expect(chapterNode.flagsCollection.isSelected, Tristate.isTrue);

      tester.semantics.performAction(find.semantics.byLabel(topic.title), SemanticsAction.tap);
      tester.semantics.performAction(find.semantics.byLabel(chapter.reference), SemanticsAction.tap);
      await tester.pump();
      expect(topicTaps, 1);
      expect(chapterTaps, 1);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('MyPassagesSheet shows calm empty state and close button dismisses sheet', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => MyPassagesSheet(
                  passages: const [],
                  onShare: (_) {},
                  onOpen: (_) {},
                  onRemove: (_) {},
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('my_passages_empty')), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
    expect(find.byKey(const Key('close_my_passages_sheet')), findsOneWidget);

    await tester.tap(find.byKey(const Key('close_my_passages_sheet')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('my_passages_sheet')), findsNothing);
  });
}

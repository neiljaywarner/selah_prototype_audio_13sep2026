import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/widgets/memorize_practice_panel.dart';

void main() {
  Future<void> pumpPanel(
    WidgetTester tester, {
    required double textScale,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          textScaler: TextScaler.linear(textScale),
        ),
        child: const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 342,
                height: 108,
                child: MemorizePracticePanel(
                  scriptureText:
                      'Love is patient, love is kind. It does not envy, it does not boast.',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('MemorizePracticePanel fits a compact 108px parent at 1x text', (
    tester,
  ) async {
    await pumpPanel(tester, textScale: 1.0);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('memorize_practice_panel')), findsOneWidget);
    expect(find.text('Memorize this passage'), findsOneWidget);
  });

  testWidgets(
    'MemorizePracticePanel has zero overflow at compact width and 2x text',
    (tester) async {
      await pumpPanel(tester, textScale: 2.0);

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('memorize_practice_panel')), findsOneWidget);
      expect(find.text('Full text'), findsOneWidget);

      final fadeFinder = find.byKey(const Key('memorize_passage_fade'));
      final fade = tester.renderObject<RenderBox>(fadeFinder);
      final scripture = tester.renderObject<RenderParagraph>(
        find.descendant(of: fadeFinder, matching: find.byType(RichText)),
      );
      final scaledLineHeight = scripture.preferredLineHeight;
      expect(fade.size.height, greaterThan(0));
      expect(fade.size.height, greaterThanOrEqualTo(scaledLineHeight));

      final parent = tester.getRect(find.byType(MemorizePracticePanel));
      final viewport = tester.getRect(fadeFinder);
      expect(
        viewport.intersect(parent).height,
        greaterThanOrEqualTo(scaledLineHeight),
      );
    },
  );
}

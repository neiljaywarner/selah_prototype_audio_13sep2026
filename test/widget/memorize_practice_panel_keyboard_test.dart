import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/widgets/memorize_practice_panel.dart';

void main() {
  const scripture = 'Love is patient.';

  Future<void> pumpPanel(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MemorizePracticePanel(scriptureText: scripture)),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool chipHasPrimaryFocus(WidgetTester tester, Key key) {
    final chipContext = tester.element(
      find.descendant(
        of: find.byKey(key),
        matching: find.byType(GestureDetector),
      ),
    );
    return Focus.of(chipContext).hasFocus;
  }

  Future<void> tabTo(WidgetTester tester, Key key) async {
    for (var i = 0; i < 6; i++) {
      if (chipHasPrimaryFocus(tester, key)) return;
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(chipHasPrimaryFocus(tester, key), isTrue);
  }

  testWidgets('reveal chips take Tab focus in order', (tester) async {
    await pumpPanel(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(
      chipHasPrimaryFocus(tester, const Key('memorize_reveal_full')),
      isTrue,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(
      chipHasPrimaryFocus(tester, const Key('memorize_reveal_first_letters')),
      isTrue,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(
      chipHasPrimaryFocus(tester, const Key('memorize_reveal_hidden')),
      isTrue,
    );
  });

  testWidgets('Enter on a focused reveal chip selects first-letter cues', (
    tester,
  ) async {
    await pumpPanel(tester);
    await tabTo(tester, const Key('memorize_reveal_first_letters'));

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.text('L___ i_ p______.'), findsOneWidget);
    expect(find.text(scripture), findsNothing);
  });

  testWidgets('Space on a focused reveal chip hides passage words', (
    tester,
  ) async {
    await pumpPanel(tester);
    await tabTo(tester, const Key('memorize_reveal_hidden'));

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();

    expect(find.text('____ __ _______.'), findsOneWidget);
    expect(find.text(scripture), findsNothing);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/app.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/focus_mode.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/widgets/memorize_practice_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpSelah(
    WidgetTester tester, {
    required Size size,
    FocusMode focusMode = FocusMode.meditateFirst,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({UserPreferences.focusModeKey: focusMode.name});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SelahApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool fullyAboveFold(WidgetTester tester, Finder finder, Size viewport) {
    final rect = tester.getRect(finder);
    final fold = Rect.fromLTWH(0, 0, viewport.width, viewport.height);
    return fold.contains(rect.topLeft) && fold.contains(rect.bottomRight - const Offset(0.1, 0.1));
  }

  testWidgets('390x844 Meditate-first gives the scripture box about 220-240 px', (tester) async {
    const viewport = Size(390, 844);
    await pumpSelah(tester, size: viewport);

    expect(find.byKey(const Key('scripture_text_box')), findsOneWidget);
    final box = tester.getSize(find.byKey(const Key('scripture_text_box')));
    expect(box.height, greaterThanOrEqualTo(220));
    expect(box.height, lessThanOrEqualTo(240));

    final play = tester.getSize(find.byKey(const Key('play_passage_button')));
    expect(play.width, 68);
    expect(play.height, 68);
    expect(fullyAboveFold(tester, find.byKey(const Key('play_passage_button')), viewport), isTrue);
  });

  testWidgets(
    '390x844 Memorize-first shows about 5-6 scripture lines and keeps Play above the fold',
    (tester) async {
      const viewport = Size(390, 844);
      await pumpSelah(tester, size: viewport, focusMode: FocusMode.memorizeFirst);

      expect(find.text('Memorize this passage'), findsNothing);
      expect(find.byKey(const Key('memorize_passage_fade')), findsOneWidget);

      final fade = tester.getSize(find.byKey(const Key('memorize_passage_fade')));
      final scripture = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(const Key('memorize_passage_fade')),
          matching: find.byType(RichText),
        ),
      );
      final visibleLines = fade.height / scripture.preferredLineHeight;
      expect(visibleLines, greaterThanOrEqualTo(5));
      expect(visibleLines, lessThanOrEqualTo(6.2));

      final play = tester.getSize(find.byKey(const Key('play_passage_button')));
      expect(play.width, 68);
      expect(play.height, 68);
      expect(find.text('Ready'), findsOneWidget);
      expect(find.textContaining('Loop 1 of ∞'), findsOneWidget);
      expect(fullyAboveFold(tester, find.text('Ready'), viewport), isTrue);
      expect(
        fullyAboveFold(tester, find.byKey(const Key('play_passage_button')), viewport),
        isTrue,
      );
    },
  );

  testWidgets('1440x900 Memorize-first lets a short passage shrink', (tester) async {
    const viewport = Size(1440, 900);
    await pumpSelah(tester, size: viewport, focusMode: FocusMode.memorizeFirst);

    expect(find.byKey(const Key('memorize_passage_fade')), findsOneWidget);
    expect(fullyAboveFold(tester, find.byKey(const Key('play_passage_button')), viewport), isTrue);
  });

  testWidgets('1280x800 keeps Play above the fold and lets a short Memorize passage shrink', (
    tester,
  ) async {
    const viewport = Size(1280, 800);
    await pumpSelah(tester, size: viewport, focusMode: FocusMode.memorizeFirst);

    expect(
      fullyAboveFold(tester, find.byKey(const Key('play_passage_button')), viewport),
      isTrue,
      reason: 'Play must remain above the 1280x800 fold',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 480,
              child: MemorizePracticePanel(
                scriptureText: 'The LORD is my shepherd; I shall not want.',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fade = tester.getSize(find.byKey(const Key('memorize_passage_fade')));
    expect(
      fade.height,
      lessThan(120),
      reason: 'A short Memorize passage should shrink instead of reserving six empty lines',
    );
  });
}

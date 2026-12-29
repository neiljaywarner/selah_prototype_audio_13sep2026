import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/app.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/focus_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async => 1,
    );
  });

  Future<void> pumpMobileMemorize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      UserPreferences.focusModeKey: FocusMode.memorizeFirst.name,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SelahApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Memorize-first keeps Ready, Loop, and Play above the 390x844 fold', (tester) async {
    await pumpMobileMemorize(tester);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('memorize_practice_panel')), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
    expect(find.textContaining('Loop 1 of ∞'), findsOneWidget);
    expect(find.byKey(const Key('play_passage_button')), findsOneWidget);

    const viewport = Rect.fromLTWH(0, 0, 390, 844);
    for (final finder in [
      find.text('Ready'),
      find.textContaining('Loop 1 of ∞'),
      find.byKey(const Key('play_passage_button')),
    ]) {
      final rect = tester.getRect(finder);
      expect(
        viewport.contains(rect.topLeft) &&
            viewport.contains(rect.bottomRight - const Offset(0.1, 0.1)),
        isTrue,
        reason: '$finder must sit fully above the 390x844 fold, got $rect',
      );
    }
  });

  testWidgets('Memorize-first passage text does not clip mid-line at rest on 390x844', (
    tester,
  ) async {
    await pumpMobileMemorize(tester);

    expect(find.byKey(const Key('memorize_passage_fade')), findsOneWidget);

    final fade = tester.renderObject<RenderBox>(find.byKey(const Key('memorize_passage_fade')));
    final scripture = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(const Key('memorize_passage_fade')),
        matching: find.byType(RichText),
      ),
    );

    final lineHeight = scripture.preferredLineHeight;
    expect(lineHeight, greaterThan(0));
    expect(
      fade.size.height / lineHeight,
      greaterThanOrEqualTo(8),
      reason: 'Memorize-first should show a generous Scripture canvas on 390x844',
    );
    final remainder = fade.size.height % lineHeight;
    final clipsMidLine = remainder > 1.0 && remainder < (lineHeight - 1.0);
    expect(
      clipsMidLine,
      isFalse,
      reason:
          'Passage viewport height ${fade.size.height} clips mid-line '
          '(lineHeight $lineHeight, remainder $remainder)',
    );
  });
}

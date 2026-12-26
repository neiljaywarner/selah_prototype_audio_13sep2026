import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/app.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';

import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/focus_mode.dart';

import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (call) async => 1);
  });

  Future<void> pumpSelah(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SelahApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('Meditate-first default gap is one of the Settings chips', () {
    expect(FocusMode.meditateFirst.defaultPauseGapSeconds, 4);
    expect(
      kSelectablePauseGapSeconds,
      contains(FocusMode.meditateFirst.defaultPauseGapSeconds),
    );
    expect(
      kSelectablePauseGapSeconds,
      contains(FocusMode.memorizeFirst.defaultPauseGapSeconds),
    );
  });

  testWidgets(
    'Meditate-first Settings highlights the active Silent Reflection Gap chip',
    (tester) async {
      await pumpSelah(tester);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SelahApp)),
      );
      final gap = container.read(chapterPlayerProvider).pauseGapSeconds;
      expect(gap, FocusMode.meditateFirst.defaultPauseGapSeconds);

      expect(find.byKey(Key('settings_gap_${gap}s')), findsOneWidget);
      final selected = tester.widget<Container>(
        find.descendant(
          of: find.byKey(Key('settings_gap_${gap}s')),
          matching: find.byType(Container),
        ).first,
      );
      final decoration = selected.decoration! as BoxDecoration;
      expect(decoration.color, const Color(0xFF6366F1));
    },
  );

  testWidgets(
    'returning to Meditate-first still highlights a Settings gap chip',
    (tester) async {
      await pumpSelah(tester);
      await tester.tap(find.byKey(const Key('focus_mode_memorize')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('focus_mode_meditate')));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SelahApp)),
      );
      final gap = container.read(chapterPlayerProvider).pauseGapSeconds;
      expect(find.byKey(Key('settings_gap_${gap}s')), findsOneWidget);
    },
  );
}

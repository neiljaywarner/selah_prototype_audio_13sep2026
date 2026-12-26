import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/app.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/audio_mode.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/focus_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final ttsSpeakCalls = <String>[];

  setUp(() {
    ttsSpeakCalls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
          call,
        ) async {
          if (call.method == 'speak') {
            ttsSpeakCalls.add(call.arguments?.toString() ?? '');
          }
          return 1;
        });
  });

  Future<SharedPreferences> pumpSelah(
    WidgetTester tester, {
    Map<String, Object> stored = const {},
  }) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    SharedPreferences.setMockInitialValues(stored);
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SelahApp(),
      ),
    );
    await tester.pumpAndSettle();
    return prefs;
  }

  testWidgets(
    'default Focus Mode is Meditate-first and hides memorize drills',
    (tester) async {
      await pumpSelah(tester);

      expect(find.byKey(const Key('focus_mode_switcher')), findsOneWidget);
      expect(find.text('Meditate-first'), findsWidgets);
      expect(find.byKey(const Key('memorize_practice_panel')), findsNothing);
      expect(find.textContaining('Loop 1 of 3'), findsOneWidget);
    },
  );

  testWidgets(
    'quick switcher opens Memorize-first practice without starting TTS',
    (tester) async {
      final prefs = await pumpSelah(tester);

      await tester.tap(find.byKey(const Key('focus_mode_memorize')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('memorize_practice_panel')), findsOneWidget);
      expect(
        find.byKey(const Key('memorize_reveal_first_letters')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('memorize_reveal_hidden')), findsOneWidget);
      expect(find.textContaining('Loop 1 of ∞'), findsOneWidget);
      expect(
        prefs.getString(UserPreferences.focusModeKey),
        FocusMode.memorizeFirst.name,
      );
      expect(ttsSpeakCalls, isEmpty);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SelahApp)),
      );
      final player = container.read(chapterPlayerProvider);
      expect(player.audioMode, AudioMode.narrator);
      expect(player.isPlaying, isFalse);
      expect(player.repetitions, -1);
      expect(player.pauseGapSeconds, 0);
    },
  );

  testWidgets('first-letter cues appear on the passage in Memorize-first', (
    tester,
  ) async {
    await pumpSelah(tester);
    await tester.tap(find.byKey(const Key('focus_mode_memorize')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('memorize_reveal_first_letters')));
    await tester.pumpAndSettle();

    expect(find.textContaining('L___ i_ p______'), findsOneWidget);
    expect(find.textContaining('Love is patient'), findsNothing);
  });

  testWidgets(
    'switching back to Meditate-first tucks drills away and restores calm defaults',
    (tester) async {
      await pumpSelah(tester);
      await tester.tap(find.byKey(const Key('focus_mode_memorize')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('focus_mode_meditate')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('memorize_practice_panel')), findsNothing);
      expect(find.textContaining('Love is patient'), findsOneWidget);
      expect(find.textContaining('Loop 1 of 3'), findsOneWidget);
      expect(ttsSpeakCalls, isEmpty);
    },
  );

  testWidgets(
    'Settings sheet can flip Focus Mode and the choice survives rebuild',
    (tester) async {
      final prefs = await pumpSelah(tester);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('settings_focus_mode_memorize')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('settings_focus_mode_memorize')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('memorize_practice_panel')), findsOneWidget);
      expect(
        prefs.getString(UserPreferences.focusModeKey),
        FocusMode.memorizeFirst.name,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const SelahApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('memorize_practice_panel')), findsOneWidget);
      expect(ttsSpeakCalls, isEmpty);
    },
  );

  testWidgets('persisted Memorize-first never auto-starts TTS on launch', (
    tester,
  ) async {
    await pumpSelah(
      tester,
      stored: {UserPreferences.focusModeKey: FocusMode.memorizeFirst.name},
    );

    expect(find.byKey(const Key('memorize_practice_panel')), findsOneWidget);
    expect(ttsSpeakCalls, isEmpty);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SelahApp)),
    );
    expect(container.read(chapterPlayerProvider).audioMode, AudioMode.narrator);
    expect(container.read(chapterPlayerProvider).isPlaying, isFalse);
  });
}

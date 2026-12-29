import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/app.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final ttsSpeakCalls = <String>[];

  setUp(() {
    ttsSpeakCalls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async {
        if (call.method == 'speak') {
          ttsSpeakCalls.add(call.arguments?.toString() ?? '');
        }
        return 1;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      null,
    );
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

  group('Focus Mode for Mary Memorizer and Mike Meditator', () {
    testWidgets('Default launch stays Meditate-first', (tester) async {
      await pumpSelah(tester);

      expect(find.byKey(const Key('focus_mode_switcher')), findsOneWidget);
      expect(find.text('Meditate-first'), findsWidgets);
      expect(find.byKey(const Key('memorize_practice_panel')), findsNothing);
      expect(find.textContaining('Loop 1 of 3'), findsOneWidget);
      expect(find.textContaining('Human Narrator'), findsOneWidget);
    });

    testWidgets('Mary can switch to Memorize-first from the player', (tester) async {
      await pumpSelah(tester);

      await tester.tap(find.byKey(const Key('focus_mode_memorize')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('memorize_practice_panel')), findsOneWidget);
      expect(find.byKey(const Key('memorize_reveal_first_letters')), findsOneWidget);
      expect(find.byKey(const Key('memorize_reveal_hidden')), findsOneWidget);
      expect(find.textContaining('Loop 1 of ∞'), findsOneWidget);
      expect(find.textContaining('Human Narrator'), findsOneWidget);
      expect(ttsSpeakCalls, isEmpty);
    });

    testWidgets('Mike can return to Meditate-first', (tester) async {
      await pumpSelah(tester);

      await tester.tap(find.byKey(const Key('focus_mode_memorize')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('memorize_reveal_first_letters')));
      await tester.pumpAndSettle();

      expect(find.textContaining('L___ i_ p______'), findsOneWidget);
      expect(find.textContaining('Love is patient'), findsNothing);

      await tester.tap(find.byKey(const Key('focus_mode_meditate')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('memorize_practice_panel')), findsNothing);
      expect(find.textContaining('Love is patient'), findsOneWidget);
      expect(find.textContaining('Loop 1 of 3'), findsOneWidget);
      expect(ttsSpeakCalls, isEmpty);
    });

    testWidgets('Focus Mode is stored and restored across app restart', (tester) async {
      final prefs = await pumpSelah(tester);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('settings_focus_mode_memorize')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('memorize_practice_panel')), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const SelahApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('memorize_practice_panel')), findsOneWidget);
      expect(find.textContaining('Loop 1 of ∞'), findsOneWidget);
      expect(find.textContaining('Human Narrator'), findsOneWidget);
      expect(ttsSpeakCalls, isEmpty);
    });
  });
}

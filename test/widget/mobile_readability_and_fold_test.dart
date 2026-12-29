import 'package:flutter/material.dart';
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

  Future<void> pumpMobile(
    WidgetTester tester, {
    double textScale = 1.0,
    FocusMode focusMode = FocusMode.meditateFirst,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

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

  testWidgets('390x844 at 1.0x keeps Play above fold and shows 14px passage cue in picker', (
    tester,
  ) async {
    await pumpMobile(tester, textScale: 1.0);

    expect(tester.takeException(), isNull);
    final playRect = tester.getRect(find.byKey(const Key('play_passage_button')));
    expect(playRect.bottom, lessThanOrEqualTo(844));

    await tester.tap(find.byKey(const Key('open_passage_picker')));
    await tester.pumpAndSettle();

    final cueFinder = find.byKey(const Key('passage_selection_cue'));
    expect(cueFinder, findsOneWidget);
    final cueText = tester.widget<Text>(cueFinder);
    expect(cueText.data, 'Tap a passage chip or search any reference above.');
    expect(cueText.style?.fontSize, greaterThanOrEqualTo(14));
  });

  testWidgets('390x844 Meditate-first at 2.0x text scale has no overflow and Play above fold', (
    tester,
  ) async {
    await pumpMobile(tester, textScale: 2.0, focusMode: FocusMode.meditateFirst);

    expect(tester.takeException(), isNull);
    final playRect = tester.getRect(find.byKey(const Key('play_passage_button')));
    expect(playRect.bottom, lessThanOrEqualTo(844));
  });

  testWidgets('390x844 Memorize-first at 2.0x text scale has no overflow and Play above fold', (
    tester,
  ) async {
    await pumpMobile(tester, textScale: 2.0, focusMode: FocusMode.memorizeFirst);

    expect(tester.takeException(), isNull);
    final playRect = tester.getRect(find.byKey(const Key('play_passage_button')));
    expect(playRect.bottom, lessThanOrEqualTo(844));
  });
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/app.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/focus_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/step/open_passage_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpSelah(
    WidgetTester tester, {
    Size size = const Size(390, 844),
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

  testWidgets('passage picker stays one tap away and keeps curated chips discoverable', (
    tester,
  ) async {
    await pumpSelah(tester);

    expect(find.byKey(const Key('passage_search_field')), findsNothing);
    expect(find.byKey(const Key('preset_chip_Matt 11:28–30')), findsNothing);
    expect(find.text('Change'), findsOneWidget);

    await openPassagePicker(tester);

    expect(find.byKey(const Key('passage_search_field')), findsOneWidget);
    expect(find.byKey(const Key('open_my_passages')), findsOneWidget);
    expect(find.byKey(const Key('preset_chip_1 Cor 13:4–7')), findsOneWidget);
    expect(find.byKey(const Key('preset_chip_Matt 11:28–30')), findsOneWidget);
    expect(find.text('Choose a passage'), findsOneWidget);
  });

  testWidgets('Memorize-first keeps slim reveal controls on the Scripture canvas', (tester) async {
    await pumpSelah(tester, focusMode: FocusMode.memorizeFirst);

    expect(find.byKey(const Key('memorize_reveal_full')), findsOneWidget);
    expect(find.byKey(const Key('memorize_reveal_first_letters')), findsOneWidget);
    expect(find.byKey(const Key('memorize_reveal_hidden')), findsOneWidget);
    expect(find.byKey(const Key('docked_player_bar')), findsOneWidget);
    expect(find.byKey(const Key('share_current_passage')), findsOneWidget);
    expect(find.byKey(const Key('playback_speed_button')), findsOneWidget);
    expect(find.byKey(const Key('sleep_timer_button')), findsOneWidget);
  });

  testWidgets('desktop reading column stays centered and narrower than the window', (tester) async {
    const viewport = Size(1280, 800);
    await pumpSelah(tester, size: viewport);

    final canvas = tester.getRect(find.byKey(const Key('scripture_text_box')));
    expect(canvas.width, lessThanOrEqualTo(680));
    expect(canvas.left, greaterThan(200));
    expect(find.byKey(const Key('docked_player_bar')), findsOneWidget);
  });
}

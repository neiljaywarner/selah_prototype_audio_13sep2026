import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/chapter_player_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/step/share_passage_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('user pause shows Paused instead of Ready', (tester) async {
    SharePassageWorld.reset();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    installPlaybackChannelMocks();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: ChapterPlayerScreen(readPlatformLink: false)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Ready'), findsOneWidget);
    expect(find.text('Paused'), findsNothing);

    await tester.tap(find.byKey(const Key('play_passage_button')));
    await tester.pump();
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump();
      final playing = ProviderScope.containerOf(tester.element(find.byType(ChapterPlayerScreen)))
          .read(chapterPlayerProvider)
          .isPlaying;
      if (playing) break;
    }

    expect(find.text('Meditating...'), findsOneWidget);

    await tester.tap(find.byKey(const Key('play_passage_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Paused'), findsOneWidget);
    expect(find.text('Ready'), findsNothing);
    expect(find.text('Meditating...'), findsNothing);
  });
}

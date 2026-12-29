import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/esv/esv_api_client.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/esv/esv_passage_policy.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/audio_mode.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/focus_mode.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/chapter_player_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/step/passage_chip_selection.dart';
import '../features/step/share_passage_harness.dart';

/// Fixture Crossway responses. No live ESV key and no copyrighted verse body.
class _FixtureEsvAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final query = '${options.queryParameters['q'] ?? ''}';
    if (options.path.contains('/passage/audio/')) {
      return ResponseBody.fromString(
        '',
        302,
        headers: {
          'location': ['https://audio.esv.org/hw/${Uri.encodeComponent(query)}.mp3'],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'canonical': query,
        'passages': <String>['Fixture scripture text for $query.\n\n'],
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpPlayer(
    WidgetTester tester, {
    FocusMode focusMode = FocusMode.meditateFirst,
    bool esv = false,
  }) async {
    SharePassageWorld.reset();
    installPlaybackChannelMocks();
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({UserPreferences.focusModeKey: focusMode.name});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          if (esv)
            esvApiClientProvider.overrideWithValue(
              EsvApiClient(
                apiKey: 'test-esv-key',
                dio: Dio(BaseOptions(baseUrl: 'https://api.esv.org/v3'))
                  ..httpClientAdapter = _FixtureEsvAdapter(),
              ),
            ),
        ],
        child: const MaterialApp(home: ChapterPlayerScreen(readPlatformLink: false)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> tapChipAndWait(WidgetTester tester, String label) async {
    await revealPassageChip(tester, label);
    final chip = find.byKey(Key('preset_chip_$label'));
    expect(chip, findsOneWidget, reason: 'Curated chip "$label" should be on screen');
    await tester.tap(chip);
    await tester.pump();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump();
      final state = ProviderScope.containerOf(tester.element(find.byType(ChapterPlayerScreen)))
          .read(chapterPlayerProvider);
      if (!state.isLoading && SharePassageWorld.narratorPlayerCalls.contains('play')) {
        break;
      }
    }
  }

  void expectNarratorAutoplay(WidgetTester tester) {
    final state = ProviderScope.containerOf(tester.element(find.byType(ChapterPlayerScreen)))
        .read(chapterPlayerProvider);
    expect(
      SharePassageWorld.narratorPlayerCalls,
      contains('play'),
      reason: 'Tapping a curated chip should start narrator audio immediately',
    );
    expect(state.isPlaying, isTrue);
    expect(state.audioMode, AudioMode.narrator);
    expect(SharePassageWorld.ttsSpeakCalls, 0);
    expect(find.text('Meditating...'), findsOneWidget);
  }

  testWidgets('Meditate-first curated chip tap starts narrator playback without TTS', (
    tester,
  ) async {
    await pumpPlayer(tester);
    expect(find.text('Ready'), findsOneWidget);

    await tapChipAndWait(tester, 'Matt 11:28–30');
    expectNarratorAutoplay(tester);
    final prefs = ProviderScope.containerOf(tester.element(find.byType(ChapterPlayerScreen)))
        .read(userPreferencesProvider);
    expect(prefs.lastPlayedQuery, isNotNull);
    expect(prefs.lastPlayedQuery!.toLowerCase(), contains('matt'));
  });

  testWidgets('Memorize-first curated chip tap starts narrator playback without TTS', (
    tester,
  ) async {
    await pumpPlayer(tester, focusMode: FocusMode.memorizeFirst);
    expect(find.byKey(const Key('memorize_practice_panel')), findsOneWidget);

    await tapChipAndWait(tester, 'Psalm 23');
    expectNarratorAutoplay(tester);
  });

  testWidgets('tapping a curated chip while audio is playing starts the new narrator clip', (
    tester,
  ) async {
    await pumpPlayer(tester, esv: true);
    await tapChipAndWait(tester, 'Matt 11:28–30');
    expectNarratorAutoplay(tester);

    SharePassageWorld.narratorPlayerCalls.clear();
    await tapChipAndWait(tester, '1 Peter 5:7–9');
    expectNarratorAutoplay(tester);
    final reference =
        tester.widget<Text>(find.byKey(const Key('current_passage_reference'))).data ?? '';
    expect(reference.replaceAll('–', '-'), '1 Peter 5:7-9');
  });

  testWidgets('ESV Memorize-first 1 Peter chip tap starts Crossway narrator without TTS', (
    tester,
  ) async {
    await pumpPlayer(tester, focusMode: FocusMode.memorizeFirst, esv: true);
    expect(find.text('Ready'), findsOneWidget);

    await tapChipAndWait(tester, '1 Peter 5:7–9');
    expectNarratorAutoplay(tester);
    expect(SharePassageWorld.ttsSpeakCalls, 0);
  });
}

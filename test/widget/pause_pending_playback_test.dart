import 'dart:async';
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
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/chapter_player_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/step/passage_chip_selection.dart';
import '../features/step/share_passage_harness.dart';

class _DelayedEsvAdapter implements HttpClientAdapter {
  final Completer<void> gate;

  _DelayedEsvAdapter(this.gate);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await gate.future;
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

  testWidgets('pause during an in-flight curated load does not start playback afterward', (
    tester,
  ) async {
    SharePassageWorld.reset();
    installPlaybackChannelMocks();
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final gate = Completer<void>();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          esvApiClientProvider.overrideWithValue(
            EsvApiClient(
              apiKey: 'test-esv-key',
              dio: Dio(BaseOptions(baseUrl: 'https://api.esv.org/v3'))
                ..httpClientAdapter = _DelayedEsvAdapter(gate),
            ),
          ),
        ],
        child: const MaterialApp(home: ChapterPlayerScreen(readPlatformLink: false)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await revealPassageChip(tester, 'Matt 11:28–30');
    await tester.tap(find.byKey(const Key('preset_chip_Matt 11:28–30')));
    await tester.pump();

    final container = ProviderScope.containerOf(tester.element(find.byType(ChapterPlayerScreen)));
    expect(container.read(chapterPlayerProvider).isLoading, isTrue);

    await container.read(chapterPlayerProvider.notifier).pause(reason: 'sleep_timer');
    gate.complete();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    }

    final state = container.read(chapterPlayerProvider);
    expect(state.isPlaying, isFalse);
    expect(state.userPaused, isTrue);
    expect(SharePassageWorld.narratorPlayerCalls, isNot(contains('play')));
    expect(find.text('Paused'), findsOneWidget);
  });

  testWidgets('completion after pause does not reopen the reflection gap', (tester) async {
    SharePassageWorld.reset();
    installPlaybackChannelMocks();
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: ChapterPlayerScreen(readPlatformLink: false)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.byKey(const Key('play_passage_button')));
    await tester.pump();
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump();
      if (find.text('Meditating...').evaluate().isNotEmpty) break;
    }
    expect(find.text('Meditating...'), findsOneWidget);

    final notifier = ProviderScope.containerOf(tester.element(find.byType(ChapterPlayerScreen)))
        .read(chapterPlayerProvider.notifier);
    // just_audio.pause can wait for a native state event the test mock never
    // emits. The player marks the pause before that await.
    unawaited(notifier.pause());
    await tester.pump();
    expect(find.text('Paused'), findsOneWidget);

    await tester.runAsync(() => notifier.debugHandleChapterPlaybackComplete());
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));

    final state = ProviderScope.containerOf(tester.element(find.byType(ChapterPlayerScreen)))
        .read(chapterPlayerProvider);
    expect(state.userPaused, isTrue);
    expect(state.isPlaying, isFalse);
    expect(state.isPausedInGap, isFalse);
    expect(find.text('Paused'), findsOneWidget);
    expect(find.text('Meditating...'), findsNothing);
  });
}

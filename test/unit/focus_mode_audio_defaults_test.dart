import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/focus_mode_notifier.dart';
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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.ryanheise.just_audio.methods'),
          (call) async => <String, dynamic>{},
        );
  });

  test(
    'switching to Memorize-first applies loop defaults without starting TTS',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(chapterPlayerProvider).repetitions, 3);
      expect(container.read(chapterPlayerProvider).pauseGapSeconds, 4);
      expect(
        container.read(chapterPlayerProvider).audioMode,
        AudioMode.narrator,
      );

      await container
          .read(focusModeProvider.notifier)
          .setMode(FocusMode.memorizeFirst);

      final player = container.read(chapterPlayerProvider);
      expect(player.repetitions, -1);
      expect(player.pauseGapSeconds, 0);
      expect(player.audioMode, AudioMode.narrator);
      expect(player.isPlaying, isFalse);
      expect(ttsSpeakCalls, isEmpty);
    },
  );

  test(
    'switching back to Meditate-first restores calm audio defaults without TTS',
    () async {
      SharedPreferences.setMockInitialValues({
        UserPreferences.focusModeKey: FocusMode.memorizeFirst.name,
      });
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await container
          .read(focusModeProvider.notifier)
          .setMode(FocusMode.meditateFirst);

      final player = container.read(chapterPlayerProvider);
      expect(player.repetitions, 3);
      expect(player.pauseGapSeconds, 4);
      expect(player.audioMode, AudioMode.narrator);
      expect(ttsSpeakCalls, isEmpty);
    },
  );

  test(
    'failed Focus Mode save restores the previous mode and audio defaults',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = UserPreferences(prefs, null, (_, _) async => false);
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          userPreferencesProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(focusModeProvider.notifier)
          .setMode(FocusMode.memorizeFirst);

      expect(container.read(focusModeProvider), FocusMode.meditateFirst);
      expect(container.read(chapterPlayerProvider).repetitions, 3);
      expect(container.read(chapterPlayerProvider).pauseGapSeconds, 4);
      expect(store.focusMode, FocusMode.meditateFirst);
    },
  );

  test(
    'thrown Focus Mode save restores defaults without surfacing an error',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = UserPreferences(
        prefs,
        null,
        (_, _) async => throw StateError('disk full'),
      );
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          userPreferencesProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(focusModeProvider.notifier)
          .setMode(FocusMode.memorizeFirst);

      expect(container.read(focusModeProvider), FocusMode.meditateFirst);
      expect(container.read(chapterPlayerProvider).repetitions, 3);
      expect(container.read(chapterPlayerProvider).pauseGapSeconds, 4);
    },
  );

  test(
    'failed Focus Mode save restores custom prior repetitions and gap',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = UserPreferences(prefs, null, (_, _) async => false);
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          userPreferencesProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);

      container.read(chapterPlayerProvider.notifier).setRepetitions(7);
      container.read(chapterPlayerProvider.notifier).setPauseGap(10);

      await container
          .read(focusModeProvider.notifier)
          .setMode(FocusMode.memorizeFirst);

      expect(container.read(focusModeProvider), FocusMode.meditateFirst);
      expect(container.read(chapterPlayerProvider).repetitions, 7);
      expect(container.read(chapterPlayerProvider).pauseGapSeconds, 10);
    },
  );

  test(
    'overlapping Focus Mode writes ignore a stale failure after a newer save',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var writes = 0;
      final firstWrite = Completer<bool>();
      final store = UserPreferences(prefs, null, (key, value) async {
        writes += 1;
        if (writes == 1) return firstWrite.future;
        return prefs.setString(key, value);
      });
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          userPreferencesProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);

      final first = container
          .read(focusModeProvider.notifier)
          .setMode(FocusMode.memorizeFirst);
      await Future<void>.delayed(Duration.zero);
      final second = container
          .read(focusModeProvider.notifier)
          .setMode(FocusMode.memorizeFirst);

      firstWrite.complete(false);
      await first;
      await second;

      expect(container.read(focusModeProvider), FocusMode.memorizeFirst);
      expect(container.read(chapterPlayerProvider).repetitions, -1);
      expect(container.read(chapterPlayerProvider).pauseGapSeconds, 0);
      expect(store.focusMode, FocusMode.memorizeFirst);
    },
  );
}

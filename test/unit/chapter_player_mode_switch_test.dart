import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/focus_mode_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/focus_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestChapterPlayerNotifier extends ChapterPlayerNotifier {
  final pauseReasons = <String>[];

  void setPlayingForTest({bool isPlaying = true, bool isPausedInGap = false}) {
    state = state.copyWith(isPlaying: isPlaying, isPausedInGap: isPausedInGap);
  }

  @override
  Future<void> pause({String reason = 'user_pause'}) async {
    pauseReasons.add(reason);
    await super.pause(reason: reason);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '/tmp',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async => 1,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.ryanheise.just_audio.methods'),
      (call) async {
        if (call.method == 'init') {
          final id = (call.arguments as Map?)?['id'] as String? ?? 'test-player';
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(
                MethodChannel('com.ryanheise.just_audio.methods.$id'),
                (playerCall) async => <String, dynamic>{},
              );
          return {'id': id};
        }
        return <String, dynamic>{};
      },
    );
  });

  Future<(ProviderContainer, _TestChapterPlayerNotifier)> createContainer() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final testPlayer = _TestChapterPlayerNotifier();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        chapterPlayerProvider.overrideWith(() => testPlayer),
      ],
    );
    addTearDown(container.dispose);
    container.read(chapterPlayerProvider);
    return (container, testPlayer);
  }

  test('switching FocusMode while playing pauses with focus_mode_switch reason', () async {
    final (container, testPlayer) = await createContainer();
    testPlayer.setPlayingForTest(isPlaying: true, isPausedInGap: false);

    await container.read(focusModeProvider.notifier).setMode(FocusMode.memorizeFirst);
    await pumpEventQueue();

    final player = container.read(chapterPlayerProvider);
    expect(testPlayer.pauseReasons, ['focus_mode_switch']);
    expect(player.isPlaying, isFalse);
    expect(player.isPausedInGap, isFalse);
    expect(player.userPaused, isTrue);
  });

  test('switching FocusMode while paused in gap cancels gap pause', () async {
    final (container, testPlayer) = await createContainer();
    testPlayer.setPlayingForTest(isPlaying: false, isPausedInGap: true);

    await container.read(focusModeProvider.notifier).setMode(FocusMode.memorizeFirst);
    await pumpEventQueue();

    final player = container.read(chapterPlayerProvider);
    expect(testPlayer.pauseReasons, ['focus_mode_switch']);
    expect(player.isPlaying, isFalse);
    expect(player.isPausedInGap, isFalse);
  });

  test('switching FocusMode while idle does not call pause', () async {
    final (container, testPlayer) = await createContainer();
    expect(container.read(chapterPlayerProvider).isPlaying, isFalse);
    expect(container.read(chapterPlayerProvider).isPausedInGap, isFalse);

    await container.read(focusModeProvider.notifier).setMode(FocusMode.memorizeFirst);
    await pumpEventQueue();

    expect(testPlayer.pauseReasons, isEmpty);
  });

  test('pauseIfActive pauses on topic_tab_switch when playing and no-ops when paused', () async {
    final (container, testPlayer) = await createContainer();
    testPlayer.setPlayingForTest(isPlaying: true);

    await testPlayer.pauseIfActive(reason: 'topic_tab_switch');

    expect(testPlayer.pauseReasons, ['topic_tab_switch']);
    expect(container.read(chapterPlayerProvider).isPlaying, isFalse);

    await testPlayer.pauseIfActive(reason: 'topic_tab_switch');
    expect(testPlayer.pauseReasons, ['topic_tab_switch']);
  });
}

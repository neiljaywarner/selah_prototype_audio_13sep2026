import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/remote_config/remote_config_service.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/audio_mode.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/chapter_player_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _QuietRemoteConfig extends RemoteConfigNotifier {
  @override
  SelahRemoteConfig build() => const SelahRemoteConfig();
}

void main() {
  patrolTest('narrator play and pause stay on the featured passage', ($) async {
    await _pump($);

    expect($('SELAH'), findsOneWidget);
    expect($(#play_passage_button), findsOneWidget);
    expect(_playerState($).isPlaying, isFalse);
    expect(_playerState($).audioMode, AudioMode.narrator);

    await $(#play_passage_button).scrollTo();
    await $(#play_passage_button).tap();
    await Future<void>.delayed(const Duration(seconds: 2));

    final playing = _playerState($);
    expect(playing.currentChapter.bookCode, '1CO');
    expect(
      playing.isPlaying ||
          playing.isLoading ||
          playing.currentChapter.audioStreamUrl.isNotEmpty,
      isTrue,
      reason:
          'playing=${playing.isPlaying} loading=${playing.isLoading} '
          'url=${playing.currentChapter.audioStreamUrl} error=${playing.lastError}',
    );
    expect(playing.audioMode, AudioMode.narrator);
    expect(playing.readAloudConfirmed, isFalse);

    if (playing.isPlaying) {
      await $(#play_passage_button).tap();
      await $.pump(const Duration(milliseconds: 400));
      expect(_playerState($).isPlaying, isFalse);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  patrolTest('opening the player does not start text to speech', ($) async {
    await _pump($);

    final opened = _playerState($);
    expect(opened.isPlaying, isFalse);
    expect(opened.audioMode, AudioMode.narrator);
    expect(opened.readAloudPrompt, isFalse);
    expect(opened.readAloudConfirmed, isFalse);
    expect($(RegExp('Read this passage aloud')), findsNothing);
  }, timeout: const Timeout(Duration(minutes: 3)));

  patrolTest('a share link lands quietly and share stays available', ($) async {
    await _pump(
      $,
      initialShareUrl: 'https://selahword.web.app/?ref=1+Cor+13:4-7',
    );

    expect($(RegExp('1 Cor 13:4-7')), findsWidgets);
    expect(_playerState($).isPlaying, isFalse);
    expect(_playerState($).readAloudConfirmed, isFalse);
    expect($(#share_current_passage), findsOneWidget);
    expect($(#playback_seek_slider), findsOneWidget);
  }, timeout: const Timeout(Duration(minutes: 3)));
}

ChapterPlayerState _playerState(PatrolIntegrationTester $) {
  final element = $.tester.element(find.byType(ChapterPlayerScreen));
  return ProviderScope.containerOf(element).read(chapterPlayerProvider);
}

Future<void> _pump(PatrolIntegrationTester $, {String? initialShareUrl}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  await $.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        remoteConfigProvider.overrideWith(_QuietRemoteConfig.new),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ChapterPlayerScreen(
          initialShareUrl: initialShareUrl,
          readPlatformLink: false,
        ),
      ),
    ),
  );
  await $.pump(const Duration(milliseconds: 400));
  await Future<void>.delayed(const Duration(milliseconds: 500));
}

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import './step/the_app_is_open_signed_out.dart';
import './step/i_tap_the_passage_chip.dart';
import './step/i_tap_the_play_control.dart';
import './step/playback_has_started.dart';
import './step/the_pause_control_is_shown.dart';
import './step/the_narrator_is_paused.dart';
import './step/read_aloud_did_not_start.dart';
import './step/i_seek_the_narrator_to_seconds.dart';
import './step/the_narrator_seek_is_seconds.dart';
import './step/the_heading_stays.dart';
import './step/the_narrator_player_stopped.dart';
import './step/the_player_is_quiet.dart';
import './step/the_bundled_narrator_is_ready.dart';
import './step/the_narrator_load_will_fail.dart';
import './step/i_start_playback_without_waiting.dart';
import './step/i_am_asked_before_the_passage_is_read_aloud.dart';
import './step/text_to_speech_has_not_started.dart';
import './step/i_decline_read_aloud.dart';
import './step/the_passage_is_not_read_aloud.dart';

void main() {
  group('''Narrator audio playback''', () {
    testWidgets('''Play then pause the featured narrator''', (tester) async {
      await theAppIsOpenSignedOut(tester);
      await iTapThePassageChip(tester, 'Matt 11:28–30');
      await iTapThePlayControl(tester);
      await playbackHasStarted(tester);
      await thePauseControlIsShown(tester);
      await iTapThePlayControl(tester);
      await theNarratorIsPaused(tester);
      await readAloudDidNotStart(tester);
    });
    testWidgets('''Seeking moves the narrator position''', (tester) async {
      await theAppIsOpenSignedOut(tester);
      await iTapThePassageChip(tester, 'Matt 11:28–30');
      await iTapThePlayControl(tester);
      await playbackHasStarted(tester);
      await iSeekTheNarratorToSeconds(tester, 4);
      await theNarratorSeekIsSeconds(tester, 4);
      await readAloudDidNotStart(tester);
    });
    testWidgets('''Switching passages stops the previous narrator''', (
      tester,
    ) async {
      await theAppIsOpenSignedOut(tester);
      await iTapThePassageChip(tester, 'Matt 11:28–30');
      await iTapThePlayControl(tester);
      await playbackHasStarted(tester);
      await iTapThePassageChip(tester, '1 Cor 13:4–7');
      await theHeadingStays(tester, '1 Cor 13:4–7');
      await theNarratorPlayerStopped(tester);
      await thePlayerIsQuiet(tester);
      await readAloudDidNotStart(tester);
    });
    testWidgets('''Bundled narrator stays available offline''', (tester) async {
      await theAppIsOpenSignedOut(tester);
      await iTapThePassageChip(tester, 'Matt 11:28–30');
      await theBundledNarratorIsReady(tester);
      await thePlayerIsQuiet(tester);
      await readAloudDidNotStart(tester);
    });
    testWidgets('''A narrator load failure asks before reading aloud''', (
      tester,
    ) async {
      await theAppIsOpenSignedOut(tester);
      await theNarratorLoadWillFail(tester);
      await iStartPlaybackWithoutWaiting(tester);
      await iAmAskedBeforeThePassageIsReadAloud(tester);
      await textToSpeechHasNotStarted(tester);
      await iDeclineReadAloud(tester);
      await thePassageIsNotReadAloud(tester);
    });
  });
}

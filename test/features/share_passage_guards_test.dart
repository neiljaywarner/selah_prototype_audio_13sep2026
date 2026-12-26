// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import './step/i_open_the_share_link_while_signed_out.dart';
import './step/i_see_a_friendly_passage_error.dart';
import './step/the_player_is_not_blank.dart';
import './step/playback_is_unavailable.dart';
import './step/sharing_the_current_passage_is_unavailable.dart';
import './step/i_am_not_asked_to_read_aloud.dart';
import './step/text_to_speech_speak_count_is.dart';
import './step/i_see_a_friendly_error_for.dart';
import './step/the_passage_playing_is.dart';
import './step/i_share_the_current_passage.dart';
import './step/the_share_link_contains.dart';
import './step/the_share_payload_contains.dart';
import './step/read_aloud_did_not_start.dart';

void main() {
  group('''Share passage guards''', () {
    testWidgets('''An unknown share reference shows a friendly error''', (
      tester,
    ) async {
      await iOpenTheShareLinkWhileSignedOut(
        tester,
        'https://selahword.web.app/?ref=NotABook+99:1',
      );
      await iSeeAFriendlyPassageError(tester);
      await thePlayerIsNotBlank(tester);
      await playbackIsUnavailable(tester);
      await sharingTheCurrentPassageIsUnavailable(tester);
      await iAmNotAskedToReadAloud(tester);
      await textToSpeechSpeakCountIs(tester, 0);
    });
    testWidgets('''A reversed verse range shows a friendly error''', (
      tester,
    ) async {
      await iOpenTheShareLinkWhileSignedOut(
        tester,
        'https://selahword.web.app/?ref=1+Cor+13:7-4',
      );
      await iSeeAFriendlyErrorFor(tester, '1 Cor 13:7-4');
      await playbackIsUnavailable(tester);
      await sharingTheCurrentPassageIsUnavailable(tester);
      await iAmNotAskedToReadAloud(tester);
    });
    testWidgets('''An out-of-range chapter shows a friendly error''', (
      tester,
    ) async {
      await iOpenTheShareLinkWhileSignedOut(
        tester,
        'https://selahword.web.app/?ref=John+99',
      );
      await iSeeAFriendlyErrorFor(tester, 'John 99');
      await playbackIsUnavailable(tester);
      await thePlayerIsNotBlank(tester);
    });
    testWidgets('''Sharing stays available for a loaded passage''', (
      tester,
    ) async {
      await thePassagePlayingIs(tester, '1 Cor 13:4-7');
      await iShareTheCurrentPassage(tester);
      await theShareLinkContains(
        tester,
        'https://selahword.web.app/?ref=1+Cor+13:4-7',
      );
      await theSharePayloadContains(tester, '1 Cor 13:4-7');
      await readAloudDidNotStart(tester);
    });
  });
}

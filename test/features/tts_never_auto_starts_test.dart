// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import './step/the_app_is_open_signed_out.dart';
import './step/the_player_is_quiet.dart';
import './step/i_am_not_asked_to_read_aloud.dart';
import './step/text_to_speech_speak_count_is.dart';
import './step/i_tap_the_passage_chip.dart';
import './step/i_open_the_share_link_while_signed_out.dart';
import './step/i_see_the_passage.dart';
import './step/i_open_settings.dart';
import './step/settings_are_open.dart';
import './step/i_close_settings.dart';
import './step/i_open_the_share_link_in_while_signed_out.dart';
import './step/i_choose_the_translation.dart';
import './step/i_am_asked_before_the_passage_is_read_aloud.dart';
import './step/text_to_speech_has_not_started.dart';
import './step/i_play_the_shared_passage.dart';
import './step/i_confirm_read_aloud.dart';
import './step/the_passage_is_read_aloud.dart';
import './step/i_have_in_my_passages.dart';
import './step/the_heading_stays.dart';

void main() {
  group('''Text to speech never starts on its own''', () {
    testWidgets('''Opening the app stays quiet''', (tester) async {
      await theAppIsOpenSignedOut(tester);
      await thePlayerIsQuiet(tester);
      await iAmNotAskedToReadAloud(tester);
      await textToSpeechSpeakCountIs(tester, 0);
    });
    testWidgets('''A passage chip does not start speech''', (tester) async {
      await theAppIsOpenSignedOut(tester);
      await iTapThePassageChip(tester, 'Matt 11:28–30');
      await thePlayerIsQuiet(tester);
      await iAmNotAskedToReadAloud(tester);
      await textToSpeechSpeakCountIs(tester, 0);
    });
    testWidgets('''A share link does not start speech''', (tester) async {
      await iOpenTheShareLinkWhileSignedOut(
        tester,
        'https://selahword.web.app/?ref=1+Cor+13:4-7',
      );
      await iSeeThePassage(tester, '1 Cor 13:4-7');
      await thePlayerIsQuiet(tester);
      await iAmNotAskedToReadAloud(tester);
      await textToSpeechSpeakCountIs(tester, 0);
    });
    testWidgets('''Opening settings does not start speech''', (tester) async {
      await theAppIsOpenSignedOut(tester);
      await iOpenSettings(tester);
      await settingsAreOpen(tester);
      await textToSpeechSpeakCountIs(tester, 0);
      await iCloseSettings(tester);
      await thePlayerIsQuiet(tester);
      await iAmNotAskedToReadAloud(tester);
    });
    testWidgets('''Changing translation does not speak''', (tester) async {
      await iOpenTheShareLinkInWhileSignedOut(
        tester,
        'https://selahword.web.app/?ref=John+16:32-33',
        'BSB',
      );
      await iChooseTheTranslation(tester, 'WEB');
      await iAmAskedBeforeThePassageIsReadAloud(tester);
      await textToSpeechHasNotStarted(tester);
      await textToSpeechSpeakCountIs(tester, 0);
    });
    testWidgets('''Confirming read aloud is required before speech''', (
      tester,
    ) async {
      await iOpenTheShareLinkInWhileSignedOut(
        tester,
        'https://selahword.web.app/?ref=John+16:32-33',
        'BSB',
      );
      await iPlayTheSharedPassage(tester);
      await iAmAskedBeforeThePassageIsReadAloud(tester);
      await textToSpeechSpeakCountIs(tester, 0);
      await iConfirmReadAloud(tester);
      await thePassageIsReadAloud(tester);
      await textToSpeechSpeakCountIs(tester, 1);
    });
    testWidgets('''A saved chapter chip stays quiet''', (tester) async {
      await iHaveInMyPassages(tester, 'John 3');
      await iTapThePassageChip(tester, 'John 3');
      await theHeadingStays(tester, 'John 3');
      await thePlayerIsQuiet(tester);
      await iAmNotAskedToReadAloud(tester);
      await textToSpeechSpeakCountIs(tester, 0);
    });
  });
}

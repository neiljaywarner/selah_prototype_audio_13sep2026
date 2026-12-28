// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter_test/flutter_test.dart';

import './step/the_app_is_open_signed_out.dart';
import './step/i_tap_the_passage_chip.dart';
import './step/the_heading_stays.dart';
import './step/the_passage_chip_is_selected.dart';
import './step/the_passage_chip_is_not_selected.dart';
import './step/playback_has_started.dart';
import './step/read_aloud_did_not_start.dart';

void main() {
  group('''A curated passage chip starts narrator playback''', () {
    testWidgets('''Tapping Matt starts narrator playback''', (tester) async {
      await theAppIsOpenSignedOut(tester);
      await iTapThePassageChip(tester, 'Matt 11:28–30');
      await theHeadingStays(tester, 'Matt 11:28–30');
      await thePassageChipIsSelected(tester, 'Matt 11:28–30');
      await thePassageChipIsNotSelected(tester, '1 Cor 13:4–7');
      await playbackHasStarted(tester);
      await readAloudDidNotStart(tester);
    });
  });
}

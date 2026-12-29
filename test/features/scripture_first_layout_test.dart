// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './step/the_selah_player_screen_is_rendered_with_no_stored_focus_mode.dart';
import './step/the_passage_picker_is_closed.dart';
import './step/i_open_the_passage_picker.dart';
import './step/curated_passage_chips_are_available.dart';
import './step/passage_search_is_available.dart';

void main() {
  group('''Scripture-first layout''', () {
    testWidgets('''Passage picker opens from the reference pill''', (tester) async {
      await theSelahPlayerScreenIsRenderedWithNoStoredFocusMode(tester);
      await thePassagePickerIsClosed(tester);
      await iOpenThePassagePicker(tester);
      await curatedPassageChipsAreAvailable(tester);
      await passageSearchIsAvailable(tester);
    });
  });
}

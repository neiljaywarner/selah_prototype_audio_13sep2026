import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: I open {'1 Cor 13:4-7'} from My passages
Future<void> iOpenFromMyPassages(WidgetTester tester, String reference) async {
  final row = find.byKey(Key('my_passage_$reference'));
  expect(row, findsOneWidget);
  await tester.ensureVisible(row);
  await tester.tap(row);
  await tester.pump();
  final play = find.byKey(const Key('play_passage_button'));
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    final sheetGone = find.byKey(const Key('my_passages_sheet')).evaluate().isEmpty;
    final pickerGone = find.byKey(const Key('passage_picker_sheet')).evaluate().isEmpty;
    if (sheetGone && pickerGone && play.hitTestable().evaluate().isNotEmpty) {
      return;
    }
  }
  expect(
    play.hitTestable(),
    findsOneWidget,
    reason: 'Play should be tappable after My Passages closes',
  );
}

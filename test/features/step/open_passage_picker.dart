import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Opens the tucked passage picker when search, chips, or My Passages are hidden.
Future<void> openPassagePicker(WidgetTester tester) async {
  final sheet = find.byKey(const Key('passage_picker_sheet'));
  final search = find.byKey(const Key('passage_search_field'));

  bool pickerReady() => sheet.evaluate().isNotEmpty && search.hitTestable().evaluate().isNotEmpty;

  if (pickerReady()) return;

  // A previous selection may still be dismissing the sheet. Wait it out so the
  // next open is not ignored and the chip tap is not aimed at a closing route.
  for (var i = 0; i < 24 && sheet.evaluate().isNotEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (pickerReady()) return;
  }

  final opener = find.byKey(const Key('open_passage_picker'));
  expect(opener, findsOneWidget, reason: 'Passage selector should stay one tap away');
  await tester.tap(opener);
  await tester.pump();
  for (var i = 0; i < 16 && !pickerReady(); i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(sheet, findsOneWidget);
  expect(search.hitTestable(), findsOneWidget);
}

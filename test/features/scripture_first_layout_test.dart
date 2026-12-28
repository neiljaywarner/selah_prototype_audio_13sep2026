import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'step/open_passage_picker.dart';
import 'step/the_app_is_open_signed_out.dart';

void main() {
  testWidgets('Passage picker opens from the reference pill', (tester) async {
    await theAppIsOpenSignedOut(tester);

    expect(find.byKey(const Key('passage_picker_sheet')), findsNothing);
    expect(find.byKey(const Key('passage_search_field')), findsNothing);

    await openPassagePicker(tester);

    expect(find.byKey(const Key('passage_search_field')), findsOneWidget);
    expect(find.byKey(const Key('preset_chip_1 Cor 13:4–7')), findsOneWidget);
    expect(find.byKey(const Key('open_my_passages')), findsOneWidget);
  });
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: curated passage chips are available
Future<void> curatedPassageChipsAreAvailable(WidgetTester tester) async {
  expect(find.byKey(const Key('preset_chip_1 Cor 13:4–7')), findsOneWidget);
  expect(find.byKey(const Key('open_my_passages')), findsOneWidget);
}

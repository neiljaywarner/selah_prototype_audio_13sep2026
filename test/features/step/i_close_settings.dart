import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: I close settings
Future<void> iCloseSettings(WidgetTester tester) async {
  final close = find.byKey(const Key('close_settings_button'));
  expect(close, findsOneWidget);
  await tester.tap(close);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

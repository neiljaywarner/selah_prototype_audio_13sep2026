import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: I open settings
Future<void> iOpenSettings(WidgetTester tester) async {
  final settings = find.byKey(const Key('open_settings_button'));
  expect(settings, findsOneWidget);
  await tester.tap(settings);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

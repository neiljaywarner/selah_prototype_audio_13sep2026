import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: the pause control is shown
Future<void> thePauseControlIsShown(WidgetTester tester) async {
  expect(find.byKey(const Key('play_passage_button')), findsOneWidget);
  expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
}

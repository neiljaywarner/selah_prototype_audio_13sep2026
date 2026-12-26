import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: sharing the current passage is unavailable
Future<void> sharingTheCurrentPassageIsUnavailable(WidgetTester tester) async {
  final button = find.byKey(const Key('share_current_passage'));
  expect(button, findsOneWidget);
  final share = tester.widget<IconButton>(button);
  expect(share.onPressed, isNull);
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: the heading stays {'Psalm 62:5-7'}
Future<void> theHeadingStays(WidgetTester tester, String reference) async {
  final heading = find.byKey(const Key('current_passage_reference'));
  expect(heading, findsOneWidget);
  final shown = tester.widget<Text>(heading).data ?? '';
  String normalize(String value) => value
      .replaceAll(RegExp(r'[–—−]'), '-')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  expect(
    normalize(shown),
    normalize(reference),
    reason: 'Heading should stay on $reference, saw "$shown"',
  );
}

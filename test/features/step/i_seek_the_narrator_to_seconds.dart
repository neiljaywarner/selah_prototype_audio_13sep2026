import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: I seek the narrator to {4} seconds
Future<void> iSeekTheNarratorToSeconds(WidgetTester tester, int seconds) async {
  final slider = find.byKey(const Key('playback_seek_slider'));
  expect(slider, findsOneWidget);
  await tester.ensureVisible(slider);
  final widget = tester.widget<Slider>(slider);
  expect(widget.onChanged, isNotNull);
  widget.onChanged!(seconds * 1000.0);
  await tester.pump();
}

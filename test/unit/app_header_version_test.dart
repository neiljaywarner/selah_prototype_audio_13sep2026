import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('app header subtitle matches pubspec version and is not stale v0.4.1', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final versionMatch = RegExp(
      r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(versionMatch, isNotNull);
    final version = versionMatch!.group(1)!;
    expect(version, '0.5.1');

    final headerSource = File('lib/src/features/meditation/presentation/chapter_player_screen.dart')
        .readAsStringSync();
    expect(headerSource, contains('Scripture Audio Meditation v$version'));
    expect(headerSource, isNot(contains('Scripture Audio Meditation v0.4.1')));
  });
}

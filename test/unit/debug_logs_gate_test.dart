import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/chapter_player_screen.dart';

void main() {
  group('shouldShowDebugLogs', () {
    test('returns false when not in debug mode and not opted in', () {
      expect(shouldShowDebugLogs(isDebugMode: false, optIn: false), isFalse);
    });

    test('returns true when opted in outside debug mode', () {
      expect(shouldShowDebugLogs(isDebugMode: false, optIn: true), isTrue);
    });

    test('returns true in debug mode without opt-in', () {
      expect(shouldShowDebugLogs(isDebugMode: true, optIn: false), isTrue);
    });
  });
}

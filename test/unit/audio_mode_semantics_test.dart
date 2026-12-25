import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/audio_mode.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/chip_semantics.dart';

void main() {
  test(
    'narrator visual label may keep the emoji while semantics stay clean',
    () {
      expect(AudioMode.narrator.label, contains('Human Narrator'));
      expect(AudioMode.narrator.semanticsLabel, 'Human Narrator');
      expect(AudioMode.narrator.semanticsLabel, isNot(contains('🎙')));
      expect(_containsEmoji(AudioMode.narrator.semanticsLabel), isFalse);
    },
  );

  test('TTS visual label may keep the emoji while semantics stay clean', () {
    expect(AudioMode.tts.label, contains('Text-to-Speech'));
    expect(AudioMode.tts.semanticsLabel, 'Text-to-Speech (TTS)');
    expect(AudioMode.tts.semanticsLabel, isNot(contains('🗣')));
    expect(_containsEmoji(AudioMode.tts.semanticsLabel), isFalse);
  });

  test('spoken chip labels turn en-dash ranges into to and drop emoji', () {
    expect(spokenChipLabel('1 Cor 13:4–7'), '1 Cor 13:4 to 7');
    expect(spokenChipLabel('🌱 Popular'), 'Popular');
    expect(spokenChipLabel('+ More (12)'), '+ More (12)');
  });
}

bool _containsEmoji(String value) {
  return value.runes.any((rune) {
    return (rune >= 0x1F300 && rune <= 0x1FAFF) ||
        (rune >= 0x2600 && rune <= 0x27BF);
  });
}

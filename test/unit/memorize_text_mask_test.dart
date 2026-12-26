import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/memorize_text.dart';

void main() {
  const verse = 'Love is patient.';

  test('full reveal keeps the original scripture wording', () {
    expect(maskScriptureForMemorize(verse, MemorizeRevealLevel.full), verse);
  });

  test('first-letter cues keep only the opening letter of each word', () {
    expect(
      maskScriptureForMemorize(verse, MemorizeRevealLevel.firstLetters),
      'L___ i_ p______.',
    );
  });

  test('hidden recall replaces letters while keeping punctuation', () {
    expect(
      maskScriptureForMemorize(verse, MemorizeRevealLevel.hidden),
      '____ __ _______.',
    );
  });

  test('empty scripture stays empty at every reveal level', () {
    for (final level in MemorizeRevealLevel.values) {
      expect(maskScriptureForMemorize('', level), '');
    }
  });
}

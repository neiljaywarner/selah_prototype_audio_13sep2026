import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/chapter_info.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/memorize_text.dart';

void main() {
  group('maskScriptureForMemorize', () {
    test('keeps (ESV) intact in firstLetters mode', () {
      expect(
        maskScriptureForMemorize('Love is patient (ESV)', MemorizeRevealLevel.firstLetters),
        'L___ i_ p______ (ESV)',
      );
    });

    test('keeps (BSB) intact in hidden mode', () {
      expect(
        maskScriptureForMemorize('Love is patient (BSB)', MemorizeRevealLevel.hidden),
        '____ __ _______ (BSB)',
      );
    });

    test('still masks ordinary parenthesized words like (amen)', () {
      expect(
        maskScriptureForMemorize('Peace (amen)', MemorizeRevealLevel.firstLetters),
        'P____ (a___)',
      );
      expect(
        maskScriptureForMemorize('Peace (amen)', MemorizeRevealLevel.hidden),
        '_____ (____)',
      );
    });
  });

  test('starter 1 Cor 13:4-7 defaults translationLabel to BSB', () {
    expect(kFeaturedChapters.first.displayTitle, '1 Cor 13:4–7');
    expect(kFeaturedChapters.first.translationLabel, 'BSB');
  });
}

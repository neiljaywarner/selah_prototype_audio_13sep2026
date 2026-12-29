/// Visual recall levels for Memorize-first practice.
enum MemorizeRevealLevel { full, firstLetters, hidden }

final _translationTagPattern = RegExp(r'^\([A-Z0-9]{2,6}\)$');

/// Masks scripture for silent recall while leaving spaces and punctuation.
String maskScriptureForMemorize(String text, MemorizeRevealLevel level) {
  if (text.isEmpty || level == MemorizeRevealLevel.full) return text;

  final buffer = StringBuffer();
  final word = StringBuffer();
  final chars = text.runes.map(String.fromCharCode).toList();

  void flushWord() {
    if (word.isEmpty) return;
    buffer.write(_maskWord(word.toString(), level));
    word.clear();
  }

  for (var i = 0; i < chars.length; i++) {
    final char = chars[i];
    if (char == '(' && word.isEmpty) {
      final closeIndex = chars.indexOf(')', i + 1);
      if (closeIndex != -1) {
        final candidate = chars.sublist(i, closeIndex + 1).join();
        if (_translationTagPattern.hasMatch(candidate)) {
          buffer.write(candidate);
          i = closeIndex;
          continue;
        }
      }
    }
    if (_isWordChar(char)) {
      word.write(char);
      continue;
    }
    final nextIsWord = i + 1 < chars.length && _isWordChar(chars[i + 1]);
    if (_isApostrophe(char) && word.isNotEmpty && nextIsWord) {
      word.write(char);
      continue;
    }
    flushWord();
    buffer.write(char);
  }
  flushWord();
  return buffer.toString();
}

bool _isWordChar(String char) {
  final code = char.codeUnitAt(0);
  final isUpper = code >= 65 && code <= 90;
  final isLower = code >= 97 && code <= 122;
  final isDigit = code >= 48 && code <= 57;
  return isUpper || isLower || isDigit;
}

bool _isApostrophe(String char) => char == "'" || char == '’';

String _maskWord(String word, MemorizeRevealLevel level) {
  if (word.isEmpty) return word;
  switch (level) {
    case MemorizeRevealLevel.full:
      return word;
    case MemorizeRevealLevel.firstLetters:
      return _maskKeepingFirstLetter(word);
    case MemorizeRevealLevel.hidden:
      return _maskAllLetters(word);
  }
}

String _maskKeepingFirstLetter(String word) {
  final buffer = StringBuffer();
  var seenLetter = false;
  for (final rune in word.runes) {
    final char = String.fromCharCode(rune);
    if (_isApostrophe(char)) {
      buffer.write(char);
      continue;
    }
    if (!seenLetter) {
      buffer.write(char);
      seenLetter = true;
    } else {
      buffer.write('_');
    }
  }
  return buffer.toString();
}

String _maskAllLetters(String word) {
  final buffer = StringBuffer();
  for (final rune in word.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_isApostrophe(char) ? char : '_');
  }
  return buffer.toString();
}

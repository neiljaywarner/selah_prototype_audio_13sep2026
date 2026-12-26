/// Visual recall levels for Memorize-first practice.
enum MemorizeRevealLevel { full, firstLetters, hidden }

/// Masks scripture for silent recall while leaving spaces and punctuation.
String maskScriptureForMemorize(String text, MemorizeRevealLevel level) {
  if (text.isEmpty || level == MemorizeRevealLevel.full) return text;

  final buffer = StringBuffer();
  final word = StringBuffer();

  void flushWord() {
    if (word.isEmpty) return;
    buffer.write(_maskWord(word.toString(), level));
    word.clear();
  }

  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    if (_isWordChar(char)) {
      word.write(char);
    } else {
      flushWord();
      buffer.write(char);
    }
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

String _maskWord(String word, MemorizeRevealLevel level) {
  if (word.isEmpty) return word;
  switch (level) {
    case MemorizeRevealLevel.full:
      return word;
    case MemorizeRevealLevel.firstLetters:
      return '${word[0]}${'_' * (word.length - 1)}';
    case MemorizeRevealLevel.hidden:
      return '_' * word.length;
  }
}

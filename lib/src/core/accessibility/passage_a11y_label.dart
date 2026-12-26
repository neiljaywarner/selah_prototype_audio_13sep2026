final RegExp _decorativeEmojiPattern = RegExp(
  r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]',
  unicode: true,
);

final RegExp _verseRangeDashPattern = RegExp(r'(\d+)\s*[-–—]\s*(\d+)');
final RegExp _extraSpacesPattern = RegExp(r'\s+');

/// Converts a visible passage or badge label into plain phrasing for screen
/// readers: strips decorative emojis and speaks verse ranges as "4 to 7"
/// instead of "4 en dash 7".
String spokenPassageLabel(String raw) => raw
    .replaceAll(_decorativeEmojiPattern, '')
    .replaceAllMapped(_verseRangeDashPattern, (m) => '${m[1]} to ${m[2]}')
    .replaceAll(_extraSpacesPattern, ' ')
    .trim();

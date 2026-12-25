/// Spoken chip labels for screen readers.
///
/// Visible chips keep en dashes and decorative emoji. Semantics announce a
/// natural range ("4 to 7") and drop emoji noise.
String spokenChipLabel(String visualLabel) {
  final withoutEmoji = visualLabel.replaceAll(
    RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]', unicode: true),
    '',
  );
  return withoutEmoji
      .replaceAll(RegExp(r'\s*[–—−]\s*'), ' to ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

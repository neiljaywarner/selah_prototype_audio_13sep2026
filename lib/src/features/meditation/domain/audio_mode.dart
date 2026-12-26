enum AudioMode { narrator, tts }

extension AudioModeX on AudioMode {
  String get label => switch (this) {
    AudioMode.narrator => '🎙️ Human Narrator',
    AudioMode.tts => '🗣️ Text-to-Speech (TTS)',
  };

  /// Clean screen-reader label without decorative emojis (Issue #275).
  String get semanticsLabel => switch (this) {
    AudioMode.narrator => 'Human Narrator',
    AudioMode.tts => 'Text-to-Speech',
  };

  bool get isNarrator => this == AudioMode.narrator;
  bool get isTts => this == AudioMode.tts;
}

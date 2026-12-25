enum AudioMode { narrator, tts }

extension AudioModeX on AudioMode {
  String get label {
    switch (this) {
      case AudioMode.narrator:
        return '🎙️ Human Narrator';
      case AudioMode.tts:
        return '🗣️ Text-to-Speech (TTS)';
    }
  }

  /// Screen-reader label. Visible chrome may keep the emoji; TalkBack and
  /// VoiceOver should hear the words only.
  String get semanticsLabel {
    switch (this) {
      case AudioMode.narrator:
        return 'Human Narrator';
      case AudioMode.tts:
        return 'Text-to-Speech (TTS)';
    }
  }

  bool get isNarrator => this == AudioMode.narrator;
  bool get isTts => this == AudioMode.tts;
}

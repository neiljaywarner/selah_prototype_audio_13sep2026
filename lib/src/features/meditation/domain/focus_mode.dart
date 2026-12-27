/// How Selah greets the listener: calm dwelling, or verse-recall practice.
///
/// [meditateFirst] is the safe default so existing meditation flows stay intact.
enum FocusMode { meditateFirst, memorizeFirst }

extension FocusModeX on FocusMode {
  String get label => switch (this) {
    FocusMode.meditateFirst => 'Meditate-first',
    FocusMode.memorizeFirst => 'Memorize-first',
  };

  String get description => switch (this) {
    FocusMode.meditateFirst =>
      'Calm passage listening and distraction-free reading',
    FocusMode.memorizeFirst =>
      'Verse recall, first-letter cues, and loop-friendly practice',
  };

  bool get isMeditateFirst => this == FocusMode.meditateFirst;
  bool get isMemorizeFirst => this == FocusMode.memorizeFirst;

  /// Memorize-first keeps the passage looping; Meditate-first keeps 3x.
  int get defaultRepetitions => isMemorizeFirst ? -1 : 3;

  /// Memorize-first drops the silent gap so recall stays close to the audio.
  int get defaultPauseGapSeconds => isMemorizeFirst ? 0 : 4;
}

/// Gap values offered as Meditation Settings chips. Keep defaults inside this list.
const List<int> kSelectablePauseGapSeconds = [0, 3, 4, 5, 10];

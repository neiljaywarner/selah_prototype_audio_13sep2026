import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferences/user_preferences.dart';
import '../domain/focus_mode.dart';
import 'chapter_player_notifier.dart';

class FocusModeNotifier extends Notifier<FocusMode> {
  @override
  FocusMode build() {
    return ref.watch(userPreferencesProvider).focusMode;
  }

  Future<void> setMode(FocusMode mode) async {
    state = mode;
    await ref.read(userPreferencesProvider).setFocusMode(mode);
    _applyAudioDefaults(mode);
  }

  /// Loop-friendly memorize defaults, or the calm meditation cadence.
  /// Never starts playback or TTS.
  void _applyAudioDefaults(FocusMode mode) {
    final player = ref.read(chapterPlayerProvider.notifier);
    player.setRepetitions(mode.defaultRepetitions);
    player.setPauseGap(mode.defaultPauseGapSeconds);
  }
}

final focusModeProvider = NotifierProvider<FocusModeNotifier, FocusMode>(
  FocusModeNotifier.new,
);

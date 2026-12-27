import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/preferences/user_preferences.dart';
import '../domain/focus_mode.dart';
import 'chapter_player_notifier.dart';

class FocusModeNotifier extends Notifier<FocusMode> {
  int _requestId = 0;

  @override
  FocusMode build() {
    return ref.watch(userPreferencesProvider).focusMode;
  }

  Future<void> setMode(FocusMode mode) async {
    final requestId = ++_requestId;
    final previous = state;
    final player = ref.read(chapterPlayerProvider);
    final previousRepetitions = player.repetitions;
    final previousPauseGapSeconds = player.pauseGapSeconds;
    state = mode;
    _applyAudioDefaults(mode);
    try {
      final saved = await ref.read(userPreferencesProvider).saveFocusMode(mode);
      if (requestId != _requestId) return;
      if (!saved) {
        _rollback(previous, previousRepetitions, previousPauseGapSeconds);
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        'Focus Mode could not be saved',
        error: error,
        stackTrace: stackTrace,
      );
      if (requestId != _requestId) return;
      _rollback(previous, previousRepetitions, previousPauseGapSeconds);
    }
  }

  void _rollback(
    FocusMode previous,
    int previousRepetitions,
    int previousPauseGapSeconds,
  ) {
    state = previous;
    final player = ref.read(chapterPlayerProvider.notifier);
    player.setRepetitions(previousRepetitions);
    player.setPauseGap(previousPauseGapSeconds);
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

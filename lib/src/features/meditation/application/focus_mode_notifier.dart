import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/preferences/user_preferences.dart';
import '../domain/focus_mode.dart';
import 'chapter_player_notifier.dart';

class FocusModeNotifier extends Notifier<FocusMode> {
  @override
  FocusMode build() {
    return ref.watch(userPreferencesProvider).focusMode;
  }

  Future<void> setMode(FocusMode mode) async {
    final previous = state;
    if (mode != previous) {
      unawaited(
        ref.read(chapterPlayerProvider.notifier).pauseIfActive(reason: 'focus_mode_switch'),
      );
    }
    state = mode;
    _applyAudioDefaults(mode);
    try {
      final saved = await ref.read(userPreferencesProvider).saveFocusMode(mode);
      if (!saved) {
        state = previous;
        _applyAudioDefaults(previous);
      }
    } catch (error, stackTrace) {
      AppLogger.error('Focus Mode could not be saved', error: error, stackTrace: stackTrace);
      state = previous;
      _applyAudioDefaults(previous);
    }
  }

  /// Loop-friendly memorize defaults, or the calm meditation cadence.
  /// Never starts playback or TTS.
  void _applyAudioDefaults(FocusMode mode) {
    final player = ref.read(chapterPlayerProvider.notifier);
    player.setRepetitions(mode.defaultRepetitions);
    player.setPauseGap(mode.defaultPauseGapSeconds);
  }
}

final focusModeProvider = NotifierProvider<FocusModeNotifier, FocusMode>(FocusModeNotifier.new);

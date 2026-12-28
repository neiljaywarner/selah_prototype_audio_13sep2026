import '../domain/audio_mode.dart';
import '../domain/bible_translation.dart';
import '../domain/chapter_info.dart';
import '../domain/passage_excerpt.dart';

class ChapterPlayerState {
  final ChapterInfo currentChapter;
  final bool isLoading;
  final bool isPlaying;
  final bool isPausedInGap;
  final bool userPaused;
  final Duration position;
  final Duration duration;
  final int repetitions;
  final int currentIteration;
  final int pauseGapSeconds;
  final bool karaokeEnabled;
  final String activeTranslation;
  final AudioMode audioMode;
  final int highlightStart;
  final int highlightEnd;
  final String? lastError;
  final String? infoNotice;
  final String processingStateName;
  final bool shuffleTranslations;
  final bool isOffline;
  final bool hasTimestamps;
  final PassageExcerpt? activeExcerpt;
  final double playbackSpeed;
  final int? sleepTimerMinutes;
  final DateTime? sleepTimerEndTime;
  final bool readAloudPrompt;
  final bool readAloudConfirmed;

  const ChapterPlayerState({
    required this.currentChapter,
    this.isLoading = false,
    this.isPlaying = false,
    this.isPausedInGap = false,
    this.userPaused = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.repetitions = 3,
    this.currentIteration = 1,
    this.pauseGapSeconds = 4,
    this.karaokeEnabled = true,
    this.activeTranslation = 'BSB',
    this.audioMode = AudioMode.narrator,
    this.highlightStart = 0,
    this.highlightEnd = 0,
    this.lastError,
    this.infoNotice,
    this.processingStateName = 'idle',
    this.shuffleTranslations = false,
    this.isOffline = false,
    this.hasTimestamps = false,
    this.activeExcerpt,
    this.playbackSpeed = 1.0,
    this.sleepTimerMinutes,
    this.sleepTimerEndTime,
    this.readAloudPrompt = false,
    this.readAloudConfirmed = false,
  });

  ChapterPlayerState copyWith({
    ChapterInfo? currentChapter,
    bool? isLoading,
    bool? isPlaying,
    bool? isPausedInGap,
    bool? userPaused,
    Duration? position,
    Duration? duration,
    int? repetitions,
    int? currentIteration,
    int? pauseGapSeconds,
    bool? karaokeEnabled,
    String? activeTranslation,
    AudioMode? audioMode,
    int? highlightStart,
    int? highlightEnd,
    String? lastError,
    String? infoNotice,
    bool clearLastError = false,
    bool clearInfoNotice = false,
    String? processingStateName,
    bool? shuffleTranslations,
    bool? isOffline,
    bool? hasTimestamps,
    PassageExcerpt? activeExcerpt,
    bool clearActiveExcerpt = false,
    double? playbackSpeed,
    int? sleepTimerMinutes,
    bool clearSleepTimer = false,
    DateTime? sleepTimerEndTime,
    bool? readAloudPrompt,
    bool? readAloudConfirmed,
  }) => ChapterPlayerState(
    currentChapter: currentChapter ?? this.currentChapter,
    isLoading: isLoading ?? this.isLoading,
    isPlaying: isPlaying ?? this.isPlaying,
    isPausedInGap: isPausedInGap ?? this.isPausedInGap,
    userPaused: userPaused ?? this.userPaused,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    repetitions: repetitions ?? this.repetitions,
    currentIteration: currentIteration ?? this.currentIteration,
    pauseGapSeconds: pauseGapSeconds ?? this.pauseGapSeconds,
    karaokeEnabled: karaokeEnabled ?? this.karaokeEnabled,
    activeTranslation: activeTranslation ?? this.activeTranslation,
    audioMode: audioMode ?? this.audioMode,
    highlightStart: highlightStart ?? this.highlightStart,
    highlightEnd: highlightEnd ?? this.highlightEnd,
    lastError: clearLastError ? null : (lastError ?? this.lastError),
    infoNotice: clearInfoNotice ? null : (infoNotice ?? this.infoNotice),
    processingStateName: processingStateName ?? this.processingStateName,
    shuffleTranslations: shuffleTranslations ?? this.shuffleTranslations,
    isOffline: isOffline ?? this.isOffline,
    hasTimestamps: hasTimestamps ?? this.hasTimestamps,
    activeExcerpt: clearActiveExcerpt ? null : (activeExcerpt ?? this.activeExcerpt),
    playbackSpeed: playbackSpeed ?? this.playbackSpeed,
    sleepTimerMinutes: clearSleepTimer ? null : (sleepTimerMinutes ?? this.sleepTimerMinutes),
    sleepTimerEndTime: clearSleepTimer ? null : (sleepTimerEndTime ?? this.sleepTimerEndTime),
    readAloudPrompt: readAloudPrompt ?? this.readAloudPrompt,
    readAloudConfirmed: readAloudConfirmed ?? this.readAloudConfirmed,
  );

  bool get isBundledAsset => currentChapter.audioStreamUrl.startsWith('assets/');

  BibleTranslation get translation => BibleTranslation.fromCode(activeTranslation);

  bool get isSleepTimerActive =>
      sleepTimerEndTime != null && sleepTimerEndTime!.isAfter(DateTime.now());

  Duration get sleepTimerRemaining =>
      isSleepTimerActive ? sleepTimerEndTime!.difference(DateTime.now()) : Duration.zero;
}

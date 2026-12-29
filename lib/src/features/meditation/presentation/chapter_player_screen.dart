import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../../core/accessibility/passage_a11y_label.dart';
import '../../../core/constants/bible_canon.dart';
import '../../../core/esv/esv_passage_policy.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/picker/bible_reference_parser.dart';
import '../../../core/preferences/saved_passage.dart';
import '../../../core/preferences/user_preferences.dart';
import '../application/chapter_player_notifier.dart';
import '../application/focus_mode_notifier.dart';
import '../application/passage_share_launcher.dart';
import '../domain/audio_mode.dart';
import '../domain/bible_translation.dart';
import '../domain/chapter_info.dart';
import '../domain/focus_mode.dart';
import '../domain/passage_excerpt.dart';
import '../domain/passage_share.dart';
import '../domain/passage_share_message.dart';
import '../domain/scripture_topic.dart';
import 'platform_share_link_host.dart';
import 'widgets/chapter_picker_dialog.dart';
import 'widgets/feature_voting_sheet.dart';
import 'widgets/focus_mode_switcher.dart';
import 'widgets/licensing_attribution_sheet.dart';
import 'widgets/memorize_practice_panel.dart';
import 'widgets/my_passages_sheet.dart';
import 'widgets/offline_indicator.dart';
import 'widgets/passage_timing_feedback_bar.dart';
import 'widgets/popular_passages_bottom_sheet.dart';
import 'widgets/settings_bottom_sheet.dart';
import 'widgets/topic_tab_bar.dart';
import 'widgets/emoji_feedback_dialog.dart';
import 'about_selah_dialog.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/karaoke/timestamp_loader.dart';
import '../../../core/remote_config/remote_config_service.dart';

class ChapterPlayerScreen extends ConsumerStatefulWidget {
  const ChapterPlayerScreen({super.key, this.initialShareUrl, this.readPlatformLink = true});

  /// Share URL or reference to open on the first frame.
  ///
  /// When null and [readPlatformLink] is true, the screen reads `?ref=` from
  /// the page URL on the web, or from Flutter's initial route on Android.
  /// A later App Link is delivered by [PlatformShareLinkHost].
  final String? initialShareUrl;

  /// Web builds read the page URL. Tests pass false so a harness URI is ignored.
  final bool readPlatformLink;

  @override
  ConsumerState<ChapterPlayerScreen> createState() => _ChapterPlayerScreenState();
}

class _ChapterPlayerScreenState extends ConsumerState<ChapterPlayerScreen> {
  late final TextEditingController _searchController;
  bool _showDebugLogs = false;
  bool _readAloudSheetOpen = false;
  bool _passagePickerOpen = false;
  bool _passagePickerCommitted = false;
  ModalRoute<dynamic>? _passagePickerRoute;
  ScriptureTopic _selectedTopic = kDefaultMeditationTopics[0];
  List<ParsedBibleReference> _searchSuggestions = [];
  final ValueNotifier<int> _passagePickerTick = ValueNotifier<int>(0);
  PlatformShareLinkHostState? _shareHost;

  @override
  void initState() {
    super.initState();
    final initialPassage =
        ref.read(chapterPlayerProvider).currentChapter.displayTitle ??
        ref.read(chapterPlayerProvider).currentChapter.reference;
    _searchController = TextEditingController(text: initialPassage);
    _searchController.addListener(_onSearchChanged);
    final incoming = _incomingShareLink();
    if (incoming != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _openIncomingShare(incoming);
      });
    }
  }

  String? _incomingShareLink() {
    final explicit = widget.initialShareUrl?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    if (!widget.readPlatformLink) return null;
    final page = PassageShareLink.refFromUri(Uri.base);
    if (page != null) return page;
    return PassageShareLink.refFromUri(
      Uri.tryParse(WidgetsBinding.instance.platformDispatcher.defaultRouteName) ?? Uri(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.readPlatformLink) return;
    final host = PlatformShareLinkHost.maybeOf(context);
    if (identical(host, _shareHost)) return;
    _shareHost?.removeListener(_onPlatformShareLink);
    _shareHost = host;
    _shareHost?.addListener(_onPlatformShareLink);
  }

  void _onPlatformShareLink() {
    final raw = _shareHost?.latestRef;
    if (raw == null || !mounted) return;
    _openIncomingShare(raw);
  }

  void _openIncomingShare(String raw) {
    final parsed = PassageShareLink.tryParse(raw);
    final notifier = ref.read(chapterPlayerProvider.notifier);
    if (parsed == null) {
      _searchController.text = '';
      notifier.rejectSharedReference(raw);
      setState(() {});
      return;
    }
    notifier.presentSharedPassage(parsed);
    _searchController.text = parsed.canonical;
    _passagePickerCommitted = true;
    _closePassagePickerIfOpen();
    setState(() {});
  }

  Future<void> _shareReference(String reference) async {
    final player = ref.read(chapterPlayerProvider);
    final payload = PassageShareLink.tryPayload(
      reference: reference,
      attribution: player.translation.shortAttribution,
      translation: player.translation,
      verseText: _loadedVerseText(reference, player),
      page: kIsWeb ? Uri.base : null,
    );
    if (!mounted) return;
    if (payload == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(PassageShareLink.friendlyError(reference))));
      return;
    }
    // The event records that words were included. It does not record them.
    AppLogger.logEvent('passage_shared', {
      'reference': payload.reference,
      'has_verse_text': payload.includesVerseText,
    });
    try {
      await ref.read(passageShareLauncherProvider).share(payload);
    } catch (error) {
      AppLogger.warning('Passage share sheet failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't share that passage."),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Link ready to share: ${payload.reference}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Scripture already on screen for this reference, or null.
  ///
  /// Sharing does not fetch a passage and does not start playback.
  String? _loadedVerseText(String reference, ChapterPlayerState player) {
    final parsed = PassageShareLink.tryParse(reference);
    String? bundled(String code) {
      if (parsed == null) return null;
      final cache = ref.read(offlineScriptureCacheProvider);
      if (parsed.startVerse == null) {
        return cache.getOfflineText(code, parsed.book.code, parsed.chapter);
      }
      return cache.getOfflineText(
        code,
        parsed.book.code,
        parsed.chapter,
        startVerse: parsed.startVerse,
        endVerse: parsed.endVerse ?? parsed.startVerse,
      );
    }

    return PassageShareMessage.textReadyToShare(
      translation: player.translation,
      onScreenText: player.currentChapter.textContent,
      samePassage: PassageShareLink.sameReference(reference, player.currentChapter.reference),
      bsbText: bundled('BSB'),
      webText: bundled('WEB'),
    );
  }

  bool _showsCuratedPill(dynamic playerState) {
    final curated = PassageExcerpt.forChapter(
      playerState.currentChapter.bookCode as String,
      playerState.currentChapter.chapterNumber as int,
    );
    if (curated == null) return false;
    final active = playerState.activeExcerpt as PassageExcerpt?;
    if (active == null) return true;
    return active.bookCode.toUpperCase() == curated.bookCode.toUpperCase() &&
        active.chapterNumber == curated.chapterNumber &&
        active.startVerse == curated.startVerse &&
        active.endVerse == curated.endVerse;
  }

  Future<void> _askBeforeReadAloud(String reference) async {
    _readAloudSheetOpen = true;
    final player = ref.read(chapterPlayerProvider.notifier);
    final requestId = player.passageRequestId;
    final allow = await showDialog<bool>(
      context: context,
      builder: (ctx) => Semantics(
        namesRoute: true,
        scopesRoute: true,
        explicitChildNodes: true,
        label: 'Read this passage aloud?',
        child: Dialog(
          backgroundColor: const Color(0xFF1E1B4B),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: ReadAloudPromptSheet(passageTitle: reference),
        ),
      ),
    );
    _readAloudSheetOpen = false;
    if (!mounted) return;
    if (!player.passageRequestIsCurrent(requestId)) {
      final current = ref.read(chapterPlayerProvider);
      if (current.readAloudPrompt) {
        final title = current.currentChapter.displayTitle ?? current.currentChapter.reference;
        await _askBeforeReadAloud(title);
      }
      return;
    }
    if (allow == true) {
      await player.confirmReadAloud(requestId: requestId);
    } else {
      player.declineReadAloud(requestId: requestId);
    }
  }

  void _showSelectedPassage(ChapterInfo chapter) {
    _searchController.text = PassageQuery.canonicalize(
      chapter.displayTitle ?? '${chapter.bookName} ${chapter.chapterNumber}',
    );
    // Curated chips start the human narrator immediately. TTS still never auto-starts.
    unawaited(_playCuratedPassage(chapter));
    setState(() => _searchSuggestions = []);
    _passagePickerCommitted = true;
    _closePassagePickerIfOpen();
  }

  Future<void> _playCuratedPassage(ChapterInfo chapter) async {
    await ref.read(chapterPlayerProvider.notifier).loadChapter(chapter, autoplay: true);
    if (!mounted) return;
    final playerState = ref.read(chapterPlayerProvider);
    if (!playerState.isPlaying) return;
    final query = resolvePassageToSave(
      fieldText: _searchController.text,
      chapter: playerState.currentChapter,
      activeExcerpt: playerState.activeExcerpt,
    );
    final already = ref.read(userPreferencesProvider).lastPlayedQuery;
    if (already?.toLowerCase() != query.toLowerCase()) {
      _notePlayed(query);
    }
  }

  void _notePlayed(String raw) {
    final pending = ref.read(userPreferencesProvider).recordRecent(raw);
    pending.whenComplete(() {
      if (mounted) setState(() {});
    });
  }

  Future<void> _saveCurrentToMyPassages() async {
    final playerState = ref.read(chapterPlayerProvider);
    final query = resolvePassageToSave(
      fieldText: _searchController.text,
      chapter: playerState.currentChapter,
      activeExcerpt: playerState.activeExcerpt,
    );
    final result = await ref
        .read(userPreferencesProvider)
        .saveMyPassage(SavedPassage(query: query, label: query));
    if (!mounted) return;
    setState(() {});
    final message = switch (result) {
      SavePassageResult.saved => 'Saved "$query" to My passages',
      SavePassageResult.alreadySaved => '"$query" is already in My passages',
      SavePassageResult.full => 'My passages is full. Remove one to save another.',
      SavePassageResult.unavailable => "Couldn't save that passage.",
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 2)));
  }

  void _closePassagePickerIfOpen() {
    unawaited(_dismissPassagePicker());
  }

  Future<void> _dismissPassagePicker() async {
    final route = _passagePickerRoute;
    if (!_passagePickerOpen || route == null || !route.isActive || !mounted) return;
    final navigator = route.navigator;
    if (navigator == null) return;
    // Pop the picker itself. Waiting for [ModalRoute.popped] lets the next
    // sheet animate in from the bottom instead of staying off-screen.
    if (route.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(route);
    }
    await route.popped;
  }

  void _afterPassagePickerClosed(VoidCallback action) {
    unawaited(() async {
      await _dismissPassagePicker();
      if (mounted) action();
    }());
  }

  void _notifyPassagePicker() {
    _passagePickerTick.value++;
  }

  Future<void> _openPassagePicker() async {
    if (_passagePickerOpen) return;
    _passagePickerOpen = true;
    _passagePickerCommitted = false;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1B4B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
          child: DraggableScrollableSheet(
            key: const Key('passage_picker_sheet'),
            expand: false,
            initialChildSize: 0.74,
            minChildSize: 0.46,
            maxChildSize: 0.94,
            builder: (context, scrollController) {
              _passagePickerRoute = ModalRoute.of(sheetContext);
              return ValueListenableBuilder<int>(
                valueListenable: _passagePickerTick,
                builder: (context, _, _) {
                  return Consumer(
                    builder: (context, sheetRef, _) {
                      return _buildPassagePicker(
                        sheetRef: sheetRef,
                        sheetContext: sheetContext,
                        scrollController: scrollController,
                      );
                    },
                  );
                },
              );
            },
          ),
        );
      },
    );
    final committed = _passagePickerCommitted;
    _passagePickerCommitted = false;
    _passagePickerOpen = false;
    _passagePickerRoute = null;
    // A dismissed draft must not outrank the passage still on screen.
    if (!committed && mounted) {
      _restoreSearchFieldToDisplayedPassage();
    }
  }

  void _restoreSearchFieldToDisplayedPassage() {
    final playerState = ref.read(chapterPlayerProvider);
    final displayed = PassageQuery.canonicalize(
      playerState.currentChapter.displayTitle ?? playerState.currentChapter.reference,
    );
    if (_searchController.text == displayed) return;
    _searchController.text = displayed;
    if (_searchSuggestions.isNotEmpty) {
      setState(() => _searchSuggestions = []);
    }
  }

  void _openMyPassages() {
    final saved = ref.read(userPreferencesProvider).myPassages;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1B4B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => MyPassagesSheet(
        passages: saved,
        onShare: (query) {
          Navigator.of(ctx).pop();
          _shareReference(query);
        },
        onOpen: (query) {
          Navigator.of(ctx).pop();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _openIncomingShare(query);
          });
        },
        onRemove: (query) async {
          await ref.read(userPreferencesProvider).removeMyPassage(query);
          if (ctx.mounted) Navigator.of(ctx).pop();
          if (mounted) setState(() {});
        },
      ),
    );
  }

  @override
  void dispose() {
    _shareHost?.removeListener(_onPlatformShareLink);
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _passagePickerTick.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final text = _searchController.text.trim();
    if (text.length >= 2 && !text.contains(':')) {
      final suggestions = BibleReferenceParser.getSuggestions(text);
      setState(() => _searchSuggestions = suggestions.take(4).toList());
    } else {
      if (_searchSuggestions.isNotEmpty) {
        setState(() => _searchSuggestions = []);
      }
    }
    _notifyPassagePicker();
  }

  void _handleSearchSubmit(String query) {
    final raw = query.trim();
    if (raw.isEmpty) return;

    setState(() => _searchSuggestions = []);
    _passagePickerCommitted = true;
    _closePassagePickerIfOpen();

    if (raw.contains(':')) {
      unawaited(_preferEsvThenExistingVerseQuery(raw));
      return;
    }

    _submitBookOrChapter(raw);
  }

  /// Verse and range searches use ESV when `ESV_API_KEY` is compiled in.
  /// Otherwise the existing narrator excerpt / bible-api.com path runs.
  Future<void> _preferEsvThenExistingVerseQuery(String raw) async {
    final played = await ref.read(chapterPlayerProvider.notifier).tryPlayEsvPassage(raw);
    if (!mounted) return;
    if (played) {
      _notePlayed(raw);
      setState(() {});
      return;
    }
    _submitColonQueryWithoutEsv(raw);
  }

  void _submitColonQueryWithoutEsv(String raw) {
    if (ref.read(esvPassagePolicyProvider).useEsvForPassages) {
      AppLogger.logEvent('request_single_verse', {'query': raw, 'esv_failed': true});
      return;
    }

    // Check for curated passages (1 Cor 13:4-7, Matt 11:28-30, Rom 8:31-39, Psalm 23)
    // If user typed a verse range (e.g. "col 1:17-20" or "matt 11:28-30")
    if (raw.contains('-') || raw.contains('–')) {
      final parsedList = BibleReferenceParser.getSuggestions(raw);
      if (parsedList.isNotEmpty) {
        final match = parsedList.first;
        final rangePattern = RegExp(r'(\d+)\s*[-–]\s*(\d+)');
        final m = rangePattern.firstMatch(raw);
        if (m != null) {
          final start = int.tryParse(m.group(1) ?? '') ?? 1;
          final end = int.tryParse(m.group(2) ?? '') ?? start;

          final hasTimestamps = TimestampLoaderService.hasCoverageForRange(
            bookCode: match.book.code,
            chapterNumber: match.chapter,
            startVerse: start,
            endVerse: end,
          );

          final displayTitle = '${match.book.name} ${match.chapter}:$start–$end';
          final customExcerpt = PassageExcerpt.customExcerpt(
            bookCode: match.book.code,
            chapterNumber: match.chapter,
            startVerse: start,
            endVerse: end,
            displayTitle: displayTitle,
          );

          // If timestamps exist for this chapter, play the custom excerpt immediately!
          if (hasTimestamps && customExcerpt != null) {
            _notePlayed(displayTitle);
            ref
                .read(chapterPlayerProvider.notifier)
                .routeAndPlayChapter(
                  bookCode: match.book.code,
                  chapterNumber: match.chapter,
                  bookName: match.book.name,
                  excerpt: customExcerpt,
                );
            setState(() {});
            return;
          }

          // Chapter does not have WhisperX timestamps yet -> log demand and present choices
          AppLogger.logEvent('passage_alignment_requested', {
            'passage': raw,
            'book': match.book.code,
            'chapter': match.chapter,
            'start_verse': start,
            'end_verse': end,
            'translation': ref.read(chapterPlayerProvider).translation.code,
          });

          _showUnalignedPassageOptions(
            rawPassage: raw,
            bookCode: match.book.code,
            chapterNumber: match.chapter,
            bookName: match.book.name,
            startVerse: start,
            endVerse: end,
          );
          return;
        }
      }
    }

    final parsedList = BibleReferenceParser.getSuggestions(raw);
    if (parsedList.isNotEmpty) {
      final match = parsedList.first;
      final excerpt = PassageExcerpt.forChapter(match.book.code, match.chapter);
      if (excerpt != null) {
        final refStr =
            excerpt.displayTitle ??
            '${match.book.name} ${match.chapter}:${excerpt.startVerse}-${excerpt.endVerse}';
        _notePlayed(refStr);
        ref
            .read(chapterPlayerProvider.notifier)
            .routeAndPlayChapter(
              bookCode: match.book.code,
              chapterNumber: match.chapter,
              bookName: match.book.name,
            );
        setState(() {});
        return;
      }
    }

    AppLogger.logEvent('request_single_verse', {'query': raw});
    _notePlayed(raw);
    ref.read(chapterPlayerProvider.notifier).fetchAndPlaySingleVerse(raw, tryEsv: false);
    setState(() {});
  }

  void _submitBookOrChapter(String raw) {
    final parsedList = BibleReferenceParser.getSuggestions(raw);
    if (parsedList.isNotEmpty) {
      final match = parsedList.first;
      final refStr = '${match.book.name} ${match.chapter}';
      _notePlayed(refStr);
      ref
          .read(chapterPlayerProvider.notifier)
          .routeAndPlayChapter(
            bookCode: match.book.code,
            chapterNumber: match.chapter,
            bookName: match.book.name,
          );
      setState(() {});
      return;
    }

    final normalized = raw.replaceAll('.', ' ').trim();
    final parts = normalized.split(RegExp(r'\s+'));

    String bookQuery = 'COL';
    int chapterNum = 1;

    if (parts.isNotEmpty) bookQuery = parts[0];
    if (parts.length >= 2) chapterNum = int.tryParse(parts[1]) ?? 1;

    final book = BibleCanon.findBook(bookQuery);
    final bookCode =
        book?.code ?? (bookQuery.length >= 3 ? bookQuery.substring(0, 3).toUpperCase() : 'COL');
    final bookName = book?.name ?? bookCode;

    if (!BibleCanon.isValidChapter(bookCode, chapterNum)) {
      final maxCh = BibleCanon.maxChapterFor(bookCode);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$bookName only has $maxCh chapter(s). Please choose 1—$maxCh.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final refStr = '$bookName $chapterNum';
    _notePlayed(refStr);
    ref
        .read(chapterPlayerProvider.notifier)
        .routeAndPlayChapter(bookCode: bookCode, chapterNumber: chapterNum, bookName: bookName);
    setState(() {});
  }

  void _requestPassageFromDevs(String passage) async {
    final translation = ref.read(chapterPlayerProvider).translation.code;
    AppLogger.logEvent('passage_requested_from_devs', {
      'passage': passage,
      'translation': translation,
    });

    FeedbackService.requestPassageAlignment(passage: passage, translationCode: translation);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Requested "$passage" ($translation)! We\'ve notified the devs to align it with WhisperX. 🕊️',
        ),
        backgroundColor: const Color(0xFF065F46),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showUnalignedPassageOptions({
    required String rawPassage,
    required String bookCode,
    required int chapterNumber,
    required String bookName,
    required int startVerse,
    required int endVerse,
  }) {
    final translation = ref.read(chapterPlayerProvider).translation.code;
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1B4B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        maintainBottomViewPadding: true,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 24 + MediaQuery.paddingOf(ctx).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.access_time_rounded, color: Color(0xFFFBBF24), size: 22),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Verse Timing Unaligned',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Verse-level WhisperX timestamps for "$rawPassage" ($translation) are not aligned yet. How would you like to meditate?',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.play_arrow_rounded, color: Color(0xFF10B981), size: 24),
                ),
                title: Text(
                  'Play Full Chapter ($bookName $chapterNumber)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Continuous human narrator audio in $translation',
                  style: const TextStyle(color: Colors.white54, fontSize: 14),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  ref
                      .read(chapterPlayerProvider.notifier)
                      .routeAndPlayChapter(
                        bookCode: bookCode,
                        chapterNumber: chapterNumber,
                        bookName: bookName,
                      );
                },
              ),
              const Divider(color: Colors.white10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBBF24).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.send_rounded, color: Color(0xFFFBBF24), size: 22),
                ),
                title: const Text(
                  'Request Passage from Devs',
                  style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Notifies developers to prioritize WhisperX alignment for this passage',
                  style: TextStyle(color: Colors.white54, fontSize: 14),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _requestPassageFromDevs(rawPassage);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openChapterPicker() => showDialog(
    context: context,
    builder: (ctx) => ChapterPickerDialog(
      onChapterSelected: (code, chapter, name) {
        final refStr = '$name $chapter';
        _searchController.text = refStr;
        setState(() => _searchSuggestions = []);
        _closePassagePickerIfOpen();
        _notePlayed(refStr);
        ref
            .read(chapterPlayerProvider.notifier)
            .routeAndPlayChapter(bookCode: code, chapterNumber: chapter, bookName: name);
        setState(() {});
      },
    ),
  );

  void _openFeatureVoting() => showModalBottomSheet(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const FeatureVotingSheet(),
  );

  void _openSettingsModal() => showModalBottomSheet(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF1E1B4B),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const SettingsBottomSheet(),
  );

  void _openSleepTimerModal(ChapterPlayerState playerState, ChapterPlayerNotifier notifier) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: const Color(0xFF1E1B4B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final options = [null, 15, 30, 45, 60];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.bedtime_rounded, color: Color(0xFFFBBF24), size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Tranquil Sleep Timer',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Audio gently fades out over 30 seconds before stopping peacefully.',
                  style: TextStyle(fontSize: 14, color: Colors.white60),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: options.map((mins) {
                    final isSel = mins == playerState.sleepTimerMinutes;
                    final label = mins == null ? 'Off' : '$mins min';
                    return ChoiceChip(
                      label: Text(label),
                      selected: isSel,
                      onSelected: (_) {
                        notifier.setSleepTimer(mins);
                        Navigator.of(ctx).pop();
                      },
                      selectedColor: const Color(0xFFFBBF24),
                      labelStyle: TextStyle(
                        color: isSel ? Colors.black : Colors.white70,
                        fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                      ),
                      backgroundColor: const Color(0xFF0F0E26),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openPopularPassagesModal() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1B4B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PopularPassagesBottomSheet(onSelectPassage: _handleSearchSubmit),
    );
  }

  void _openTestedPassagesModal() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1B4B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _TestedPassagesBottomSheet(
        onSelectPassage: (query) {
          Navigator.of(ctx).pop();
          _handleSearchSubmit(query);
        },
        onRequestPassage: () {
          Navigator.of(ctx).pop();
          _showUnalignedPassageOptions(
            rawPassage: 'Custom Passage',
            bookCode: 'PSA',
            chapterNumber: 91,
            bookName: 'Psalm',
            startVerse: 1,
            endVerse: 4,
          );
        },
      ),
    );
  }

  void _openLicensingAttribution(BibleTranslation translation) =>
      LicensingAttributionSheet.show(context, translation: translation);

  @override
  Widget build(BuildContext context) {
    final playerState = ref.watch(chapterPlayerProvider);
    final notifier = ref.read(chapterPlayerProvider.notifier);
    ref.listen<ChapterPlayerState>(chapterPlayerProvider, (previous, next) {
      final opened = next.readAloudPrompt && previous?.readAloudPrompt != true;
      if (!opened || _readAloudSheetOpen) return;
      _readAloudSheetOpen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _askBeforeReadAloud(next.currentChapter.reference);
      });
    });
    final remoteConfig = ref.watch(remoteConfigProvider);
    final showWip = ref.watch(workInProgressFeaturesProvider);
    final isFeatureVotingEnabled = remoteConfig.featureVotingEnabled || showWip;
    final policy = ref.watch(esvPassagePolicyProvider);
    final focusMode = ref.watch(focusModeProvider);
    final compactPlayer = MediaQuery.sizeOf(context).width <= 430;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E26),
        elevation: 0,
        toolbarHeight: compactPlayer ? 48 : 56,
        titleSpacing: compactPlayer ? 12 : 16,
        title: Row(
          children: [
            Container(
              padding: EdgeInsets.all(compactPlayer ? 6 : 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFFFBBF24)]),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.graphic_eq_rounded,
                color: const Color(0xFF0F0E26),
                size: compactPlayer ? 16 : 20,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'SELAH',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: compactPlayer ? 16 : 18,
                        letterSpacing: 1.2,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Scripture Audio Meditation v0.5.1',
                      style: TextStyle(fontSize: 12, color: Colors.indigo.shade200),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (playerState.isOffline)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: OfflineIndicator(
                isOffline: playerState.isOffline,
                isBundled: playerState.isBundledAsset,
              ),
            ),
          if (isFeatureVotingEnabled)
            IconButton(
              icon: const Icon(Icons.how_to_vote_rounded, color: Color(0xFFFBBF24)),
              tooltip: 'Feature Roadmap & Feedback',
              onPressed: _openFeatureVoting,
            ),
          IconButton(
            icon: const Icon(Icons.info_outline_rounded, color: Colors.indigoAccent),
            tooltip: 'About Selah',
            onPressed: () => AboutSelahDialog.show(context),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white70),
            tooltip: 'Settings',
            onPressed: _openSettingsModal,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
            tooltip: 'More Options',
            color: const Color(0xFF1E1B4B),
            onSelected: (value) {
              switch (value) {
                case 'feedback':
                  EmojiFeedbackDialog.show(
                    context,
                    currentChapter:
                        playerState.currentChapter.displayTitle ??
                        playerState.currentChapter.reference,
                    translation: playerState.activeTranslation,
                  );
                  break;
                case 'about':
                  AboutSelahDialog.show(context);
                  break;
                case 'console':
                  setState(() => _showDebugLogs = !_showDebugLogs);
                  break;
                case 'logs':
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => TalkerScreen(talker: AppLogger.talker)),
                  );
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'feedback',
                child: Row(
                  children: [
                    Icon(Icons.favorite_rounded, color: Color(0xFFFBBF24), size: 20),
                    SizedBox(width: 12),
                    Text('Prayer & Feedback', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'about',
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: Colors.indigoAccent, size: 20),
                    SizedBox(width: 12),
                    Text('About Selah', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'console',
                child: Row(
                  children: [
                    Icon(
                      _showDebugLogs ? Icons.bug_report : Icons.bug_report_outlined,
                      color: _showDebugLogs ? Colors.greenAccent : Colors.white70,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _showDebugLogs ? 'Hide Diagnostics' : 'Show Diagnostics',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logs',
                child: Row(
                  children: [
                    Icon(Icons.monitor_heart_outlined, color: Colors.cyanAccent, size: 20),
                    SizedBox(width: 12),
                    Text('Talker Live Logs', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        maintainBottomViewPadding: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final tightHeight = constraints.maxHeight <= 860;
            final gap = tightHeight ? 4.0 : 8.0;
            final playerColumn = Column(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: compactPlayer ? double.infinity : 680),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          compactPlayer ? 12 : 24,
                          tightHeight ? 4 : (compactPlayer ? 6 : 12),
                          compactPlayer ? 12 : 24,
                          tightHeight ? 2 : 4,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (remoteConfig.announcementBannerText.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF312E81), Color(0xFF1E1B4B)],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFFBBF24).withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.campaign_rounded,
                                      color: Color(0xFFFBBF24),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        remoteConfig.announcementBannerText,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: gap),
                            ],
                            const FocusModeSwitcher(compact: true),
                            SizedBox(height: gap),
                            _buildPassageSelector(playerState),
                            if (playerState.infoNotice != null) ...[
                              SizedBox(height: gap),
                              _buildNoticeBanner(
                                icon: Icons.info_outline_rounded,
                                iconColor: const Color(0xFFFBBF24),
                                borderColor: const Color(0xFF6366F1),
                                textColor: Colors.white70,
                                message: playerState.infoNotice!,
                              ),
                            ],
                            if (playerState.lastError != null) ...[
                              SizedBox(height: gap),
                              _buildNoticeBanner(
                                icon: Icons.warning_amber_rounded,
                                iconColor: Colors.redAccent,
                                borderColor: Colors.redAccent,
                                textColor: Colors.redAccent,
                                message: playerState.lastError!,
                              ),
                            ],
                            SizedBox(height: gap),
                            Expanded(
                              child: _buildScriptureCanvas(
                                playerState: playerState,
                                focusMode: focusMode,
                                compactPlayer: compactPlayer,
                                policy: policy,
                                notifier: notifier,
                              ),
                            ),
                            if (_showDebugLogs) _buildDebugConsole(playerState),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
            // Landscape and other short windows cannot fit the fixed chrome,
            // a usable Scripture viewport, and the docked player at once.
            const shortBodyHeight = 420.0;
            if (constraints.maxHeight < shortBodyHeight) {
              return SingleChildScrollView(
                child: SizedBox(height: shortBodyHeight, child: playerColumn),
              );
            }
            return playerColumn;
          },
        ),
      ),
      // Keep playback above snackbars so Play stays tappable after a save.
      bottomNavigationBar: _buildDockedPlayerBar(
        playerState: playerState,
        notifier: notifier,
        remoteConfig: remoteConfig,
        compactPlayer: compactPlayer,
      ),
    );
  }

  Widget _buildNoticeBanner({
    required IconData icon,
    required Color iconColor,
    required Color borderColor,
    required Color textColor,
    required String message,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: borderColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: TextStyle(fontSize: 14, color: textColor)),
          ),
        ],
      ),
    );
  }

  Widget _buildPassageSelector(ChapterPlayerState playerState) {
    final reference =
        playerState.currentChapter.displayTitle ?? playerState.currentChapter.reference;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: 'Change passage, $reference',
            child: Material(
              color: const Color(0xFF1E1B4B),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                key: const Key('open_passage_picker'),
                borderRadius: BorderRadius.circular(14),
                onTap: _openPassagePicker,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, size: 18, color: Color(0xFF818CF8)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          reference.isEmpty ? 'Choose a passage' : reference,
                          key: const Key('current_passage_reference'),
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.newsreader(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFFBBF24),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Change',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white54,
                        ),
                      ),
                      const Icon(Icons.expand_more_rounded, size: 18, color: Colors.white54),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          key: const Key('save_current_passage'),
          onPressed: playerState.currentChapter.bookCode.isEmpty ? null : _saveCurrentToMyPassages,
          icon: const Icon(Icons.bookmark_add_outlined, color: Color(0xFFFBBF24)),
          tooltip: 'Save to My passages',
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xFF1E1B4B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.all(10),
          ),
        ),
      ],
    );
  }

  Widget _buildScriptureCanvas({
    required ChapterPlayerState playerState,
    required FocusMode focusMode,
    required bool compactPlayer,
    required EsvPassagePolicy policy,
    required ChapterPlayerNotifier notifier,
  }) {
    return Container(
      key: const Key('scripture_text_box'),
      padding: EdgeInsets.fromLTRB(
        compactPlayer ? 14 : 20,
        compactPlayer ? 6 : 16,
        compactPlayer ? 14 : 20,
        compactPlayer ? 4 : 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1B4B).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              if (playerState.currentChapter.bookCode.isNotEmpty && !playerState.readAloudPrompt)
                Flexible(
                  child: Semantics(
                    key: const Key('audio_mode_badge'),
                    container: true,
                    label: playerState.audioMode.semanticsLabel,
                    excludeSemantics: true,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: playerState.audioMode.isNarrator
                            ? Colors.indigo.withValues(alpha: 0.4)
                            : const Color(0xFFFBBF24).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: playerState.audioMode.isNarrator
                              ? const Color(0xFF6366F1)
                              : const Color(0xFFFBBF24),
                        ),
                      ),
                      child: Text(
                        playerState.audioMode.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: playerState.audioMode.isNarrator
                              ? Colors.white
                              : const Color(0xFFFBBF24),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 6),
              const Spacer(),
              if (!compactPlayer && policy.showApiBibleTranslations)
                Flexible(child: _buildTranslationToggle(playerState, notifier, policy))
              else if (!policy.showApiBibleTranslations)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F0E26),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: const Text(
                    'ESV',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          if (compactPlayer && policy.showApiBibleTranslations) ...[
            const SizedBox(height: 2),
            Align(
              alignment: Alignment.centerRight,
              child: _buildTranslationToggle(playerState, notifier, policy),
            ),
          ],
          if (_showsCuratedPill(playerState)) ...[
            const SizedBox(height: 2),
            const Text(
              'Curated Selah Meditation',
              style: TextStyle(
                color: Color(0xFF6EE7B7),
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ],
          SizedBox(height: compactPlayer ? 2 : 8),
          Expanded(
            child: KeyedSubtree(
              key: const Key('scripture_reading_viewport'),
              child: focusMode.isMemorizeFirst
                  ? MemorizePracticePanel(scriptureText: playerState.currentChapter.textContent)
                  : _KaraokeTextDisplay(playerState: playerState),
            ),
          ),
          if (playerState.currentChapter.bookCode.isNotEmpty)
            InkWell(
              key: const Key('player_attribution_button'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => _openLicensingAttribution(playerState.translation),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      playerState.translation.isLicensed
                          ? Icons.verified_user_outlined
                          : Icons.public_rounded,
                      size: 13,
                      color: playerState.translation.isLicensed
                          ? const Color(0xFFFBBF24)
                          : Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        playerState.translation.shortAttribution,
                        style: TextStyle(
                          fontSize: 12,
                          color: playerState.translation.isLicensed
                              ? const Color(0xFFFBBF24)
                              : Colors.white70,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 14,
                      color: playerState.translation.isLicensed
                          ? const Color(0xFFFBBF24)
                          : Colors.white38,
                    ),
                  ],
                ),
              ),
            ),
          if (!ref.watch(esvPassagePolicyProvider).useEsvForPassages &&
              playerState.activeTranslation != BibleTranslation.esv.code)
            PassageTimingFeedbackBar(
              key: const Key('passage_timing_feedback_bar'),
              passageTitle:
                  playerState.currentChapter.displayTitle ?? playerState.currentChapter.reference,
              translationCode: playerState.activeTranslation,
              hasTimestamps: playerState.hasTimestamps,
            ),
        ],
      ),
    );
  }

  Widget _buildTranslationToggle(
    ChapterPlayerState playerState,
    ChapterPlayerNotifier notifier,
    EsvPassagePolicy policy,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: const Color(0xFF0F0E26),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: policy.selectableTranslations.map((tr) {
                final isSelected = playerState.activeTranslation == tr.code;
                return GestureDetector(
                  onTap: () => notifier.setTranslation(tr.code),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF6366F1) : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tr.shortLabel,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : Colors.white54,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(width: 6),
          Tooltip(
            message: playerState.shuffleTranslations
                ? 'Translation Shuffle ON (Cycles BSB ↔ WEB ↔ NIV per repeat)'
                : 'Turn on Translation Shuffle across repetitions',
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => notifier.toggleShuffleTranslations(),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: playerState.shuffleTranslations
                        ? const Color(0xFFFBBF24).withValues(alpha: 0.25)
                        : const Color(0xFF0F0E26),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: playerState.shuffleTranslations
                          ? const Color(0xFFFBBF24)
                          : Colors.white12,
                      width: playerState.shuffleTranslations ? 1.5 : 1.0,
                    ),
                  ),
                  child: Icon(
                    Icons.shuffle_rounded,
                    size: 16,
                    color: playerState.shuffleTranslations
                        ? const Color(0xFFFBBF24)
                        : Colors.white54,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPassagePicker({
    required WidgetRef sheetRef,
    required BuildContext sheetContext,
    required ScrollController scrollController,
  }) {
    final playerState = sheetRef.watch(chapterPlayerProvider);
    final userPrefs = sheetRef.watch(userPreferencesProvider);
    final remoteConfig = sheetRef.watch(remoteConfigProvider);

    return SafeArea(
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Choose a passage',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
              IconButton(
                tooltip: 'Close passage picker',
                onPressed: () => Navigator.of(sheetContext).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white54),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('passage_search_field'),
                  controller: _searchController,
                  style: const TextStyle(fontSize: 14),
                  onSubmitted: _handleSearchSubmit,
                  decoration: InputDecoration(
                    hintText: 'Search Book & Chapter (e.g. Jn, Col 3, Ps 23)',
                    filled: true,
                    fillColor: const Color(0xFF0F0E26),
                    prefixIcon: const Icon(Icons.search, size: 20, color: Colors.indigo),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _handleSearchSubmit(_searchController.text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
                child: const Text('Play', style: TextStyle(color: Colors.white)),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _openChapterPicker,
                icon: const Icon(Icons.menu_book_rounded, color: Color(0xFFFBBF24)),
                tooltip: 'Browse All 66 Books',
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF0F0E26),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.all(12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Tap a passage chip or search any reference above.',
            key: Key('passage_selection_cue'),
            style: TextStyle(fontSize: 14, color: Colors.white70),
          ),
          if (_searchSuggestions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _searchSuggestions.map((suggestion) {
                return ActionChip(
                  backgroundColor: const Color(0xFF0F0E26),
                  side: const BorderSide(color: Color(0xFF6366F1)),
                  label: Text(
                    suggestion.displayName,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () {
                    _searchController.text = suggestion.displayName;
                    _handleSearchSubmit(suggestion.displayName);
                  },
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('open_my_passages'),
              onPressed: () => _afterPassagePickerClosed(_openMyPassages),
              icon: const Icon(Icons.bookmarks_outlined, size: 16, color: Color(0xFFFBBF24)),
              label: const Text(
                'My Passages',
                style: TextStyle(
                  color: Color(0xFFFBBF24),
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (remoteConfig.enableTopicTabs)
            TopicTabBar(
              topics: kDefaultMeditationTopics,
              selectedTopic: _selectedTopic,
              activeReference: playerState.currentChapter.reference,
              onTopicSelected: (topic) {
                setState(() => _selectedTopic = topic);
                _notifyPassagePicker();
              },
              onChapterSelected: _showSelectedPassage,
            )
          else
            _buildPassageChipWrap(playerState: playerState, userPrefs: userPrefs),
        ],
      ),
    );
  }

  Widget _buildPassageChipWrap({
    required ChapterPlayerState playerState,
    required UserPreferences userPrefs,
  }) {
    final bookmarked = userPrefs.myPassages.map((p) => p.query).toList();
    final recent = userPrefs.recentPassages.map((p) => p.query).toList();
    final savedList = <String>[
      ...bookmarked,
      ...recent.where(
        (query) => !bookmarked.any((saved) => saved.toLowerCase() == query.toLowerCase()),
      ),
    ];
    final savedSet = bookmarked.map((s) => PassageQuery.canonicalize(s).toLowerCase()).toSet();
    String canon(String value) => PassageQuery.canonicalize(value).toLowerCase();
    final allChips = <({String label, ChapterInfo? chapter, bool isSaved})>[
      ...kFeaturedChapters.map(
        (c) => (
          label: c.displayTitle ?? c.reference,
          chapter: c as ChapterInfo?,
          isSaved:
              savedSet.contains(canon(c.reference)) ||
              savedSet.contains(canon(c.displayTitle ?? '')),
        ),
      ),
      ...savedList
          .where(
            (s) => !kFeaturedChapters.any(
              (c) => canon(c.reference) == canon(s) || canon(c.displayTitle ?? '') == canon(s),
            ),
          )
          .map(
            (s) => (
              label: s,
              chapter: null as ChapterInfo?,
              isSaved: bookmarked.any((saved) => saved.toLowerCase() == s.toLowerCase()),
            ),
          ),
    ];

    return Wrap(
      key: const Key('passage_chip_row'),
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in allChips)
          _PresetChip(
            label: item.label,
            isSelected: _passageChipIsSelected(playerState.currentChapter, item.label),
            isBookmarked: item.isSaved,
            onTap: () {
              if (item.chapter != null) {
                _showSelectedPassage(item.chapter!);
              } else {
                final parsed = PassageShareLink.tryParse(item.label);
                if (parsed != null && parsed.hasVerseRange) {
                  _openIncomingShare(parsed.canonical);
                } else {
                  _handleSearchSubmit(item.label);
                }
              }
            },
          ),
        _PresetChip(
          label: '🌱 Popular',
          icon: Icons.auto_awesome_rounded,
          isSelected: false,
          onTap: () {
            _afterPassagePickerClosed(_openPopularPassagesModal);
          },
        ),
        _PresetChip(
          label: '+ More (12)',
          icon: Icons.library_books_rounded,
          isSelected: false,
          onTap: () {
            _afterPassagePickerClosed(_openTestedPassagesModal);
          },
        ),
      ],
    );
  }

  Widget _buildDockedPlayerBar({
    required ChapterPlayerState playerState,
    required ChapterPlayerNotifier notifier,
    required SelahRemoteConfig remoteConfig,
    required bool compactPlayer,
  }) {
    return Material(
      key: const Key('docked_player_bar'),
      color: const Color(0xFF12102A),
      elevation: 12,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 4, 12, 6 + MediaQuery.paddingOf(context).bottom),
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: compactPlayer ? double.infinity : 680),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (MediaQuery.sizeOf(context).height >= 500) ...[
                  SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: const Color(0xFFFBBF24),
                      inactiveTrackColor: Colors.white12,
                      thumbColor: const Color(0xFFFBBF24),
                      trackHeight: 3,
                      overlayShape: SliderComponentShape.noOverlay,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                    ),
                    child: Slider(
                      min: 0,
                      max: playerState.duration.inMilliseconds.toDouble() > 0
                          ? playerState.duration.inMilliseconds.toDouble()
                          : 1.0,
                      value: playerState.position.inMilliseconds.toDouble().clamp(
                        0.0,
                        playerState.duration.inMilliseconds.toDouble() > 0
                            ? playerState.duration.inMilliseconds.toDouble()
                            : 1.0,
                      ),
                      onChanged: (val) => notifier.seek(Duration(milliseconds: val.toInt())),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatDuration(playerState.position),
                          style: const TextStyle(fontSize: 12, color: Colors.white54),
                        ),
                        Text(
                          _formatDuration(playerState.duration),
                          style: const TextStyle(fontSize: 12, color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Row(
                  children: [
                    Expanded(
                      child: _BreathCadenceIndicator(
                        isPausedInGap: playerState.isPausedInGap,
                        isPlaying: playerState.isPlaying,
                        isUserPaused: playerState.userPaused,
                        gapSeconds: playerState.pauseGapSeconds,
                      ),
                    ),
                    if (playerState.currentChapter.bookCode.isNotEmpty)
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            key: const Key('cycle_repetitions_chip'),
                            onTap: () {
                              final repsList = remoteConfig.parsedKnobOptions;
                              final currentIdx = repsList.indexOf(playerState.repetitions);
                              final nextReps = currentIdx >= 0
                                  ? repsList[(currentIdx + 1) % repsList.length]
                                  : repsList.first;
                              notifier.setRepetitions(nextReps);
                              AppLogger.logEvent('select_knob_value', {
                                'selected_repetitions': nextReps,
                                'knob_variant_group': repsList.length > 5
                                    ? 'slider_1_to_25'
                                    : 'curated_1_3_7_inf',
                                'source': 'player_screen_loop_chip',
                              });
                              final label = nextReps == -1
                                  ? 'Continuous ∞ Loop'
                                  : '${nextReps}x Repeat';
                              ScaffoldMessenger.of(context).removeCurrentSnackBar();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Walking Repetitions: $label'),
                                  duration: const Duration(seconds: 2),
                                  backgroundColor: const Color(0xFF4338CA),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFBBF24).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFFBBF24).withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.repeat_rounded,
                                    color: Color(0xFFFBBF24),
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Loop ${playerState.currentIteration} of ${playerState.repetitions == -1 ? "∞" : playerState.repetitions}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFFFBBF24),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _compactAudioChip(
                        key: const Key('playback_speed_button'),
                        onTap: () {
                          final current = playerState.playbackSpeed;
                          final next = current == 0.75
                              ? 0.85
                              : current == 0.85
                              ? 1.0
                              : current == 1.0
                              ? 1.1
                              : 0.75;
                          notifier.setPlaybackSpeed(next);
                        },
                        highlighted: playerState.playbackSpeed != 1.0,
                        child: Row(
                          children: [
                            Icon(
                              Icons.speed_rounded,
                              size: 14,
                              color: playerState.playbackSpeed != 1.0
                                  ? const Color(0xFFFBBF24)
                                  : Colors.white70,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${playerState.playbackSpeed}x',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: playerState.playbackSpeed != 1.0
                                    ? const Color(0xFFFBBF24)
                                    : Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      playerState.isLoading
                          ? Semantics(
                              label: 'Loading passage',
                              child: const CircularProgressIndicator(color: Color(0xFFFBBF24)),
                            )
                          : Semantics(
                              button: true,
                              enabled: playerState.currentChapter.bookCode.isNotEmpty,
                              identifier: 'play_passage_button',
                              label: playerState.isPlaying ? 'Pause passage' : 'Play passage',
                              child: GestureDetector(
                                key: const Key('play_passage_button'),
                                onTap: playerState.currentChapter.bookCode.isEmpty
                                    ? null
                                    : () {
                                        if (!playerState.isPlaying) {
                                          final query = resolvePassageToSave(
                                            fieldText: _searchController.text,
                                            chapter: playerState.currentChapter,
                                            activeExcerpt: playerState.activeExcerpt,
                                          );
                                          final already = ref
                                              .read(userPreferencesProvider)
                                              .lastPlayedQuery;
                                          if (already?.toLowerCase() != query.toLowerCase()) {
                                            _notePlayed(query);
                                          }
                                        }
                                        notifier.togglePlayPause();
                                      },
                                child: Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: playerState.currentChapter.bookCode.isEmpty
                                        ? const Color(0xFF3A3658)
                                        : null,
                                    gradient: playerState.currentChapter.bookCode.isEmpty
                                        ? null
                                        : const LinearGradient(
                                            colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
                                          ),
                                    boxShadow: playerState.currentChapter.bookCode.isEmpty
                                        ? null
                                        : const [
                                            BoxShadow(
                                              color: Color(0x40FBBF24),
                                              blurRadius: 16,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                  ),
                                  child: Icon(
                                    playerState.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 38,
                                    color: playerState.currentChapter.bookCode.isEmpty
                                        ? Colors.white38
                                        : Colors.black,
                                  ),
                                ),
                              ),
                            ),
                      const SizedBox(width: 16),
                      _compactAudioChip(
                        key: const Key('sleep_timer_button'),
                        onTap: () => _openSleepTimerModal(playerState, notifier),
                        highlighted: playerState.isSleepTimerActive,
                        child: Row(
                          children: [
                            Icon(
                              playerState.isSleepTimerActive
                                  ? Icons.bedtime_rounded
                                  : Icons.bedtime_outlined,
                              size: 16,
                              color: playerState.isSleepTimerActive
                                  ? const Color(0xFFFBBF24)
                                  : Colors.white70,
                            ),
                            if (playerState.isSleepTimerActive) ...[
                              const SizedBox(width: 4),
                              Text(
                                '${playerState.sleepTimerMinutes}m',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFFBBF24),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        key: const Key('share_current_passage'),
                        tooltip: 'Share this passage',
                        onPressed: playerState.currentChapter.bookCode.isEmpty
                            ? null
                            : () => _shareReference(playerState.currentChapter.reference),
                        icon: Icon(
                          Icons.ios_share_rounded,
                          color: playerState.currentChapter.bookCode.isEmpty
                              ? Colors.white24
                              : const Color(0xFFFBBF24),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _compactAudioChip({
    required Key key,
    required VoidCallback onTap,
    required bool highlighted,
    required Widget child,
  }) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1B4B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: highlighted ? const Color(0xFFFBBF24) : Colors.white12),
        ),
        child: child,
      ),
    );
  }

  Widget _buildDebugConsole(ChapterPlayerState playerState) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        height: 140,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF09081A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.indigo.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.terminal, color: Colors.greenAccent, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Diagnostic Console',
                      style: TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () {
                    final report = AppLogger.exportDiagnosticReport(
                      activeTranslation: playerState.activeTranslation,
                      currentChapter: playerState.currentChapter.reference,
                      audioMode: playerState.audioMode.name,
                    );
                    Clipboard.setData(ClipboardData(text: report));
                    AppLogger.logEvent('export_diagnostic_logs', {
                      'chapter': playerState.currentChapter.reference,
                      'translation': playerState.activeTranslation,
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Sanitized diagnostic logs copied to clipboard & logged.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 14, color: Color(0xFFFBBF24)),
                  label: const Text(
                    'Copy / Send Logs',
                    style: TextStyle(fontSize: 14, color: Color(0xFFFBBF24)),
                  ),
                ),
              ],
            ),
            Expanded(
              child: ListView.builder(
                itemCount: AppLogger.logs.length,
                itemBuilder: (ctx, idx) {
                  final log = AppLogger.logs[idx];
                  final isErr = log.contains('🔴');
                  return Text(
                    log,
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: 'monospace',
                      color: isErr ? Colors.redAccent : Colors.white70,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }
}

/// One chip matches the loaded passage. En dashes on curated labels and
/// hyphens on `?ref=` links are the same reference.
bool _passageChipIsSelected(ChapterInfo chapter, String label) {
  final loaded = PassageQuery.canonicalize(chapter.displayTitle ?? chapter.reference).toLowerCase();
  final chip = PassageQuery.canonicalize(label).toLowerCase();
  return loaded.isNotEmpty && loaded == chip;
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.isBookmarked = false,
    this.icon,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isBookmarked;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final a11yLabel = spokenPassageLabel(label);
    return Semantics(
      key: Key('preset_chip_$label'),
      container: true,
      button: true,
      selected: isSelected,
      label: a11yLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF6366F1) : const Color(0xFF1E1B4B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF818CF8)
                    : const Color(0xFF3730A3).withValues(alpha: 0.8),
                width: isSelected ? 1.5 : 1.0,
              ),
            ),
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: 14,
                      color: isSelected ? Colors.white : const Color(0xFFFBBF24),
                    ),
                    const SizedBox(width: 6),
                  ] else if (isBookmarked) ...[
                    const Icon(Icons.bookmark_rounded, size: 14, color: Color(0xFFFBBF24)),
                    const SizedBox(width: 6),
                  ] else if (isSelected) ...[
                    const Icon(Icons.check_rounded, size: 14, color: Colors.white),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    label,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      color: isSelected ? Colors.white : const Color(0xFFF8FAFC),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      fontSize: 14,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KaraokeTextDisplay extends StatefulWidget {
  const _KaraokeTextDisplay({required this.playerState});

  final dynamic playerState;

  @override
  State<_KaraokeTextDisplay> createState() => _KaraokeTextDisplayState();
}

class _KaraokeTextDisplayState extends State<_KaraokeTextDisplay> {
  final ScrollController _scrollController = ScrollController();
  int _lastHighlightStart = -1;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _KaraokeTextDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final curStart = widget.playerState.highlightStart as int;
    final curChapter = widget.playerState.currentChapter;
    final oldChapter = oldWidget.playerState.currentChapter;

    // Reset scroll if chapter changed
    if (curChapter != oldChapter && _scrollController.hasClients) {
      _scrollController.jumpTo(0);
      _lastHighlightStart = -1;
      return;
    }

    if (curStart != _lastHighlightStart && curStart > 0 && _scrollController.hasClients) {
      _lastHighlightStart = curStart;
      final text = widget.playerState.currentChapter.textContent as String;
      if (text.isNotEmpty) {
        final progress = (curStart / text.length).clamp(0.0, 1.0);
        final maxScroll = _scrollController.position.maxScrollExtent;
        if (maxScroll > 0) {
          final targetOffset = (maxScroll * progress).clamp(0.0, maxScroll);
          _scrollController.animateTo(
            targetOffset,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.playerState.currentChapter.textContent as String;
    Widget content;

    final compact = MediaQuery.sizeOf(context).width <= 430;
    final scriptureStyle = GoogleFonts.newsreader(
      fontSize: compact ? 18 : 20,
      height: 1.55,
      color: Colors.white.withValues(alpha: 0.92),
    );

    if (widget.playerState.highlightEnd > widget.playerState.highlightStart &&
        widget.playerState.highlightEnd <= text.length) {
      final before = text.substring(0, widget.playerState.highlightStart);
      final word = text.substring(
        widget.playerState.highlightStart,
        widget.playerState.highlightEnd,
      );
      final after = text.substring(widget.playerState.highlightEnd);

      content = RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: scriptureStyle,
          children: [
            TextSpan(text: before),
            TextSpan(
              text: word,
              style: const TextStyle(
                backgroundColor: Color(0xFFFBBF24),
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextSpan(text: after),
          ],
        ),
      );
    } else {
      content = Text(text, textAlign: TextAlign.center, style: scriptureStyle);
    }

    return SingleChildScrollView(
      controller: _scrollController,
      physics: const ClampingScrollPhysics(),
      child: content,
    );
  }
}

class _TestedPassagesBottomSheet extends ConsumerStatefulWidget {
  const _TestedPassagesBottomSheet({required this.onSelectPassage, required this.onRequestPassage});

  final void Function(String query) onSelectPassage;
  final VoidCallback onRequestPassage;

  @override
  ConsumerState<_TestedPassagesBottomSheet> createState() => _TestedPassagesBottomSheetState();
}

class _TestedPassagesBottomSheetState extends ConsumerState<_TestedPassagesBottomSheet> {
  CatalogTier? _overrideTier;

  @override
  Widget build(BuildContext context) {
    final activeTier = _overrideTier ?? ref.watch(catalogTierProvider);
    final passages = activeTier == CatalogTier.curated12
        ? kCurated12Excerpts
        : activeTier == CatalogTier.biblical40
        ? kBiblical40Excerpts
        : kSoftLaunch77Excerpts;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return SafeArea(
          maintainBottomViewPadding: true,
          child: Container(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + MediaQuery.paddingOf(context).bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.verified_rounded, color: Color(0xFFFBBF24), size: 22),
                    const SizedBox(width: 8),
                    const Text(
                      'Scripture Meditation Catalog',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white54),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                Text(
                  '${passages.length} contemplative passages with calibrated verse boundaries & reflective pacing.',
                  style: TextStyle(fontSize: 14, color: Colors.indigo.shade200),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text('🌿 Curated 12 (${kCurated12Excerpts.length})'),
                        selected: activeTier == CatalogTier.curated12,
                        selectedColor: const Color(0xFF6366F1),
                        backgroundColor: const Color(0xFF0F0E26),
                        labelStyle: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: activeTier == CatalogTier.curated12
                              ? Colors.white
                              : Colors.white60,
                        ),
                        onSelected: (val) {
                          if (val) setState(() => _overrideTier = CatalogTier.curated12);
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text('📜 Biblical 40 (${kBiblical40Excerpts.length})'),
                        selected: activeTier == CatalogTier.biblical40,
                        selectedColor: const Color(0xFF6366F1),
                        backgroundColor: const Color(0xFF0F0E26),
                        labelStyle: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: activeTier == CatalogTier.biblical40
                              ? Colors.white
                              : Colors.white60,
                        ),
                        onSelected: (val) {
                          if (val) setState(() => _overrideTier = CatalogTier.biblical40);
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text('🕊️ The 77 (${kSoftLaunch77Excerpts.length})'),
                        selected:
                            activeTier == CatalogTier.softLaunch77 ||
                            activeTier == CatalogTier.allPassages,
                        selectedColor: const Color(0xFF6366F1),
                        backgroundColor: const Color(0xFF0F0E26),
                        labelStyle: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color:
                              (activeTier == CatalogTier.softLaunch77 ||
                                  activeTier == CatalogTier.allPassages)
                              ? Colors.white
                              : Colors.white60,
                        ),
                        onSelected: (val) {
                          if (val) setState(() => _overrideTier = CatalogTier.softLaunch77);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    itemCount: passages.length,
                    separatorBuilder: (_, _) => const Divider(color: Colors.white10, height: 1),
                    itemBuilder: (context, index) {
                      final item = passages[index];
                      final titleStr =
                          item.displayTitle ??
                          '${item.bookCode} ${item.chapterNumber}:${item.startVerse}–${item.endVerse}';
                      final descStr = item.theme ?? 'Curated Selah Meditation';

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        title: Row(
                          children: [
                            Text(
                              titleStr,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: index < 12
                                    ? const Color(0xFF064E3B).withValues(alpha: 0.8)
                                    : index < 40
                                    ? const Color(0xFF312E81).withValues(alpha: 0.8)
                                    : const Color(0xFF701A75).withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                index < 12
                                    ? '🌿 Curated'
                                    : index < 40
                                    ? '📜 Biblical 40'
                                    : '🕊️ The 77',
                                style: TextStyle(
                                  color: index < 12
                                      ? const Color(0xFF34D399)
                                      : index < 40
                                      ? const Color(0xFFA5B4FC)
                                      : const Color(0xFFF472B6),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          descStr,
                          style: const TextStyle(color: Colors.white60, fontSize: 14),
                        ),
                        trailing: const Icon(
                          Icons.play_circle_fill_rounded,
                          color: Color(0xFF6366F1),
                          size: 28,
                        ),
                        onTap: () => widget.onSelectPassage(titleStr),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.add_rounded, color: Color(0xFFFBBF24)),
                    label: const Text(
                      'Request Another Passage',
                      style: TextStyle(color: Color(0xFFFBBF24)),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFFBBF24)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: widget.onRequestPassage,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BreathCadenceIndicator extends StatefulWidget {
  const _BreathCadenceIndicator({
    required this.isPausedInGap,
    required this.isPlaying,
    required this.isUserPaused,
    required this.gapSeconds,
  });

  final bool isPausedInGap;
  final bool isPlaying;
  final bool isUserPaused;
  final int gapSeconds;

  @override
  State<_BreathCadenceIndicator> createState() => _BreathCadenceIndicatorState();
}

class _BreathCadenceIndicatorState extends State<_BreathCadenceIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 4));
    _scaleAnimation = Tween<double>(
      begin: 0.85,
      end: 1.25,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine));
    _glowAnimation = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine));
    if (widget.isPausedInGap) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(_BreathCadenceIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPausedInGap && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.isPausedInGap && _controller.isAnimating) {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isPausedInGap) {
      return AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final isExhaling = _controller.status == AnimationStatus.reverse;
          final breathLabel = isExhaling ? 'Exhale stillness...' : 'Inhale peace...';
          return Row(
            children: [
              Transform.scale(
                scale: _scaleAnimation.value,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFBBF24)
                        .withValues(alpha: _glowAnimation.value.clamp(0.0, 1.0)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFBBF24)
                            .withValues(alpha: (0.5 * _glowAnimation.value).clamp(0.0, 1.0)),
                        blurRadius: 8 * _scaleAnimation.value,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '🌿 $breathLabel (${widget.gapSeconds}s)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFFDE68A),
                    letterSpacing: 0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );
        },
      );
    }

    return Row(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.isPlaying ? Colors.greenAccent : Colors.grey,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            widget.isPlaying ? 'Meditating...' : (widget.isUserPaused ? 'Paused' : 'Ready'),
            style: const TextStyle(fontSize: 14, color: Colors.white70),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

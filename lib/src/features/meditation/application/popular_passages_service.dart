import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/remote_config/remote_config_service.dart';
import '../domain/popular_passage.dart';

final popularPassagesServiceProvider = Provider<PopularPassagesService>((ref) {
  return PopularPassagesService();
});

class PopularPassagesResult {
  final List<PopularPassage> passages;
  final bool isOfflineOrError;
  final bool hasLiveData;

  const PopularPassagesResult({
    required this.passages,
    this.isOfflineOrError = false,
    this.hasLiveData = false,
  });
}

class PopularPassagesService {
  static const String _collectionName = 'popular_passages';
  static const Duration defaultPlayDebounce = Duration(minutes: 5);

  final Dio _dio;
  final String _projectId;
  final Duration _playDebounce;
  final DateTime Function() _now;
  final Map<String, DateTime> _recentPlayTimestamps = <String, DateTime>{};

  PopularPassagesService({
    Dio? dio,
    String projectId = kFirestoreProjectId,
    Duration playDebounce = defaultPlayDebounce,
    DateTime Function()? now,
  }) : _dio = dio ?? Dio(),
       _projectId = projectId.trim(),
       _playDebounce = playDebounce.isNegative ? Duration.zero : playDebounce,
       _now = now ?? DateTime.now;

  String get _documentsBasePath => 'projects/$_projectId/databases/(default)/documents';

  String get _collectionUrl =>
      'https://firestore.googleapis.com/v1/$_documentsBasePath/$_collectionName';

  String get _commitUrl => 'https://firestore.googleapis.com/v1/$_documentsBasePath:commit';

  /// Fetches live community popular passages from Cloud Firestore.
  /// Never invents or returns fake counts.
  Future<PopularPassagesResult> fetchPopularPassages({
    PopularSortBy sortBy = PopularSortBy.byPlays,
    int limit = 30,
  }) async {
    try {
      final orderByField = switch (sortBy) {
        PopularSortBy.byPlays => 'playCount desc',
        PopularSortBy.byLoops => 'loopCount desc',
        PopularSortBy.byRecent => 'lastPlayedAt desc',
      };
      final response = await _dio.get<Map<String, dynamic>>(
        _collectionUrl,
        queryParameters: {'orderBy': orderByField, 'pageSize': limit},
      );

      if (response.statusCode != 200 || response.data == null) {
        return const PopularPassagesResult(
          passages: kSuggestedPopularPassages,
          isOfflineOrError: true,
          hasLiveData: false,
        );
      }

      final rawDocs = response.data!['documents'] as List<dynamic>? ?? const [];
      final livePassages = rawDocs
          .whereType<Map<String, dynamic>>()
          .map(PopularPassage.fromFirestoreDocument)
          .where((p) => p.hasLiveActivity)
          .toList();

      if (livePassages.isEmpty) {
        return const PopularPassagesResult(
          passages: kSuggestedPopularPassages,
          isOfflineOrError: false,
          hasLiveData: false,
        );
      }

      sortPassages(livePassages, sortBy: sortBy);
      return PopularPassagesResult(
        passages: livePassages,
        isOfflineOrError: false,
        hasLiveData: true,
      );
    } catch (e) {
      AppLogger.info('Popular passages Firestore fetch unavailable: $e');
      return const PopularPassagesResult(
        passages: kSuggestedPopularPassages,
        isOfflineOrError: true,
        hasLiveData: false,
      );
    }
  }

  /// Sorts a list of [PopularPassage] items in-place according to [sortBy].
  static void sortPassages(List<PopularPassage> list, {required PopularSortBy sortBy}) {
    list.sort((a, b) {
      switch (sortBy) {
        case PopularSortBy.byPlays:
          final cmp = b.playCount.compareTo(a.playCount);
          if (cmp != 0) return cmp;
          return b.loopCount.compareTo(a.loopCount);
        case PopularSortBy.byLoops:
          final cmp = b.loopCount.compareTo(a.loopCount);
          if (cmp != 0) return cmp;
          return b.playCount.compareTo(a.playCount);
        case PopularSortBy.byRecent:
          final aTime = a.lastPlayedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.lastPlayedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final cmp = bTime.compareTo(aTime);
          if (cmp != 0) return cmp;
          return b.playCount.compareTo(a.playCount);
      }
    });
  }

  /// Atomically increments `playCount` by +1 in Firestore for [reference].
  /// Debounced per normalized passage ID so rapid play/pause taps do not inflate counts.
  Future<bool> recordPlay(String reference) async {
    final cleanRef = _cleanReference(reference);
    if (cleanRef.isEmpty) return false;

    final docId = normalizePopularPassageId(cleanRef);
    if (docId.isEmpty) return false;

    final now = _now();
    final lastRecorded = _recentPlayTimestamps[docId];
    if (lastRecorded != null && now.difference(lastRecorded) < _playDebounce) {
      return false;
    }
    _recentPlayTimestamps[docId] = now;

    final canonicalRef = findSuggestedPassageMetadata(docId)?.reference ?? cleanRef;
    final ok = await _commitIncrement(
      docId: docId,
      reference: canonicalRef,
      playIncrement: 1,
      loopIncrement: 0,
    );
    if (!ok) {
      _recentPlayTimestamps.remove(docId);
    }
    return ok;
  }

  /// Atomically increments `loopCount` by +1 in Firestore when a meditation loop finishes.
  Future<bool> recordLoop(String reference) async {
    final cleanRef = _cleanReference(reference);
    if (cleanRef.isEmpty) return false;

    final docId = normalizePopularPassageId(cleanRef);
    if (docId.isEmpty) return false;

    final canonicalRef = findSuggestedPassageMetadata(docId)?.reference ?? cleanRef;
    return _commitIncrement(
      docId: docId,
      reference: canonicalRef,
      playIncrement: 0,
      loopIncrement: 1,
    );
  }

  Future<bool> _commitIncrement({
    required String docId,
    required String reference,
    required int playIncrement,
    required int loopIncrement,
  }) async {
    try {
      final documentName = '$_documentsBasePath/$_collectionName/$docId';
      final response = await _dio.post<Map<String, dynamic>>(
        _commitUrl,
        data: {
          'writes': [
            {
              'update': {
                'name': documentName,
                'fields': {
                  'reference': {'stringValue': reference},
                },
              },
              'updateMask': {
                'fieldPaths': ['reference'],
              },
              'updateTransforms': [
                {
                  'fieldPath': 'playCount',
                  'increment': {'integerValue': '$playIncrement'},
                },
                {
                  'fieldPath': 'loopCount',
                  'increment': {'integerValue': '$loopIncrement'},
                },
                {'fieldPath': 'lastPlayedAt', 'setToServerValue': 'REQUEST_TIME'},
              ],
            },
          ],
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      AppLogger.info('Popular passage increment skipped for $docId: $e');
      return false;
    }
  }

  String _cleanReference(String raw) {
    final trimmed = raw.replaceAll(RegExp(r'\s*\([A-Z0-9]+\)\s*$'), '').trim();
    if (trimmed.length > 80) {
      return trimmed.substring(0, 80).trim();
    }
    return trimmed;
  }
}

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/popular_passages_service.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/popular_passage.dart';

class _FakeHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _FakeHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  group('normalizePopularPassageId', () {
    test('normalizes full, abbreviated, and en-dash references to the same ID', () {
      expect(normalizePopularPassageId('1 Corinthians 13:4–7'), equals('1_corinthians_13_4_7'));
      expect(normalizePopularPassageId('1 Cor 13:4-7'), equals('1_corinthians_13_4_7'));
      expect(normalizePopularPassageId('1 Cor 13:4-7 (ESV)'), equals('1_corinthians_13_4_7'));
      expect(normalizePopularPassageId('Psalm 23'), equals('psalm_23'));
      expect(normalizePopularPassageId('Ps 23'), equals('psalm_23'));
      expect(normalizePopularPassageId('Matthew 11:28–30'), equals('matthew_11_28_30'));
    });
  });

  group('kSuggestedPopularPassages', () {
    test('contains zero fake/hardcoded play or loop counts', () {
      expect(kSuggestedPopularPassages, isNotEmpty);
      for (final p in kSuggestedPopularPassages) {
        expect(p.playCount, equals(0), reason: '${p.reference} must not have fake playCount');
        expect(p.loopCount, equals(0), reason: '${p.reference} must not have fake loopCount');
        expect(p.hasLiveActivity, isFalse);
      }
    });
  });

  group('PopularPassagesService', () {
    test('parses live Firestore documents, enriches curated metadata, and sorts top-N', () async {
      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpAdapter((options) async {
        expect(options.method, equals('GET'));
        expect(options.uri.path, endsWith('/popular_passages'));
        return ResponseBody.fromString(
          '''
          {
            "documents": [
              {
                "name": "projects/selahwordapp/databases/(default)/documents/popular_passages/psalm_23",
                "fields": {
                  "reference": {"stringValue": "Psalm 23"},
                  "playCount": {"integerValue": "7"},
                  "loopCount": {"integerValue": "14"},
                  "lastPlayedAt": {"timestampValue": "2026-12-27T18:00:00Z"}
                }
              },
              {
                "name": "projects/selahwordapp/databases/(default)/documents/popular_passages/1_corinthians_13_4_7",
                "fields": {
                  "reference": {"stringValue": "1 Corinthians 13:4–7"},
                  "playCount": {"integerValue": "12"},
                  "loopCount": {"integerValue": "5"},
                  "lastPlayedAt": {"timestampValue": "2026-12-27T17:00:00Z"}
                }
              },
              {
                "name": "projects/selahwordapp/databases/(default)/documents/popular_passages/john_3_16",
                "fields": {
                  "reference": {"stringValue": "John 3:16"},
                  "playCount": {"integerValue": "3"},
                  "loopCount": {"integerValue": "0"},
                  "lastPlayedAt": {"timestampValue": "2026-12-27T19:30:00Z"}
                }
              }
            ]
          }
          ''',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = PopularPassagesService(dio: dio);

      final byPlays = await service.fetchPopularPassages(sortBy: PopularSortBy.byPlays);
      expect(byPlays.hasLiveData, isTrue);
      expect(byPlays.isOfflineOrError, isFalse);
      expect(byPlays.passages.map((p) => p.id), ['1_corinthians_13_4_7', 'psalm_23', 'john_3_16']);
      // Curated passage gets title/theme enrichment; custom passage gets default theme
      expect(byPlays.passages.first.title, equals('Love is Patient, Love is Kind'));
      expect(byPlays.passages.first.playCount, equals(12));
      expect(byPlays.passages.last.reference, equals('John 3:16'));
      expect(byPlays.passages.last.theme, equals('Scripture'));

      final byLoops = await service.fetchPopularPassages(sortBy: PopularSortBy.byLoops);
      expect(byLoops.passages.first.id, equals('psalm_23'));
      expect(byLoops.passages.first.loopCount, equals(14));

      final byRecent = await service.fetchPopularPassages(sortBy: PopularSortBy.byRecent);
      expect(byRecent.passages.first.id, equals('john_3_16'));
    });

    test('returns honest empty state with zero fake numbers when Firestore has no docs', () async {
      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpAdapter((options) async {
        return ResponseBody.fromString(
          '{}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = PopularPassagesService(dio: dio);
      final result = await service.fetchPopularPassages();
      expect(result.hasLiveData, isFalse);
      expect(result.isOfflineOrError, isFalse);
      expect(result.passages, isNotEmpty);
      for (final p in result.passages) {
        expect(p.playCount, equals(0));
        expect(p.loopCount, equals(0));
      }
    });

    test('returns honest offline state with zero fake numbers when Firestore fails', () async {
      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpAdapter((options) async {
        throw DioException(requestOptions: options, message: 'Offline');
      });

      final service = PopularPassagesService(dio: dio);
      final result = await service.fetchPopularPassages();
      expect(result.hasLiveData, isFalse);
      expect(result.isOfflineOrError, isTrue);
      for (final p in result.passages) {
        expect(p.playCount, equals(0));
        expect(p.loopCount, equals(0));
      }
    });

    test('recordPlay sends atomic +1 commit and debounces rapid replays of same passage', () async {
      final capturedRequests = <Map<String, dynamic>>[];
      var currentTime = DateTime.utc(2026, 12, 27, 20, 0, 0);

      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpAdapter((options) async {
        expect(options.method, equals('POST'));
        expect(options.uri.path, endsWith('/documents:commit'));
        capturedRequests.add(Map<String, dynamic>.from(options.data as Map));
        return ResponseBody.fromString(
          '{"writeResults": [{}]}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = PopularPassagesService(
        dio: dio,
        playDebounce: const Duration(minutes: 5),
        now: () => currentTime,
      );

      // First play succeeds
      expect(await service.recordPlay('1 Cor 13:4-7'), isTrue);
      expect(capturedRequests.length, equals(1));

      final write = (capturedRequests.first['writes'] as List).first as Map<String, dynamic>;
      final update = write['update'] as Map<String, dynamic>;
      expect(
        update['name'],
        equals(
          'projects/selahwordapp/databases/(default)/documents/popular_passages/1_corinthians_13_4_7',
        ),
      );
      expect(
        ((update['fields'] as Map)['reference'] as Map)['stringValue'],
        equals('1 Corinthians 13:4–7'),
      );
      final transforms = write['updateTransforms'] as List;
      expect(transforms.length, equals(3));
      expect((transforms[0] as Map)['fieldPath'], equals('playCount'));
      expect(((transforms[0] as Map)['increment'] as Map)['integerValue'], equals('1'));
      expect((transforms[1] as Map)['fieldPath'], equals('loopCount'));
      expect(((transforms[1] as Map)['increment'] as Map)['integerValue'], equals('0'));
      expect((transforms[2] as Map)['fieldPath'], equals('lastPlayedAt'));
      expect((transforms[2] as Map)['setToServerValue'], equals('REQUEST_TIME'));

      // Rapid replay within 5 minutes is debounced
      currentTime = currentTime.add(const Duration(seconds: 30));
      expect(await service.recordPlay('1 Corinthians 13:4–7'), isFalse);
      expect(capturedRequests.length, equals(1));

      // Different passage is not blocked
      expect(await service.recordPlay('Psalm 23'), isTrue);
      expect(capturedRequests.length, equals(2));

      // After cooldown expires, same passage increments again
      currentTime = currentTime.add(const Duration(minutes: 6));
      expect(await service.recordPlay('1 Corinthians 13:4–7'), isTrue);
      expect(capturedRequests.length, equals(3));
    });

    test('recordLoop sends atomic +1 loopCount commit', () async {
      final capturedRequests = <Map<String, dynamic>>[];
      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpAdapter((options) async {
        capturedRequests.add(Map<String, dynamic>.from(options.data as Map));
        return ResponseBody.fromString(
          '{"writeResults": [{}]}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = PopularPassagesService(dio: dio);
      expect(await service.recordLoop('Psalm 23'), isTrue);
      expect(capturedRequests.length, equals(1));

      final write = (capturedRequests.first['writes'] as List).first as Map<String, dynamic>;
      final transforms = write['updateTransforms'] as List;
      expect(((transforms[0] as Map)['increment'] as Map)['integerValue'], equals('0'));
      expect(((transforms[1] as Map)['increment'] as Map)['integerValue'], equals('1'));
    });

    test('serializes and deserializes PopularPassage cleanly', () {
      final original = PopularPassage(
        id: 'psalm_23',
        reference: 'Psalm 23',
        title: 'The Lord is My Shepherd',
        theme: 'Comfort',
        playCount: 4,
        loopCount: 9,
        lastPlayedAt: DateTime.utc(2026, 12, 27, 20, 0, 0),
      );
      final revived = PopularPassage.fromJson(original.toJson());
      expect(revived.id, equals(original.id));
      expect(revived.reference, equals(original.reference));
      expect(revived.playCount, equals(4));
      expect(revived.loopCount, equals(9));
      expect(revived.lastPlayedAt, equals(original.lastPlayedAt));
    });
  });
}

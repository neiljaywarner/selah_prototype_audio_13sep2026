import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/youversion/youversion_verse_image.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.payload);

  final Map<String, dynamic> payload;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final sampleResponse = <String, dynamic>{
    'data': [
      {
        'id': 'img_1co13',
        'image_url':
            'https://cdn.youversion.com/images/base/abc/1080x1920.jpg?v=1',
        'passage_id': '1CO.13.4-7',
        'attribution': '© YouVersion',
        'language_tag': 'en',
        'width': 1080,
        'height': 1920,
        'aspect_ratio': 0.562,
      },
    ],
  };

  group('toYvpPassageId', () {
    test('converts single verses, en-dash ranges, and chapter-only refs safely', () {
      expect(toYvpPassageId('1 Cor 13:4–7'), '1CO.13.4-7');
      expect(toYvpPassageId('1 Cor 13:4-7'), '1CO.13.4-7');
      expect(toYvpPassageId('John 3:16'), 'JHN.3.16');
      // Chapter-only IDs return HTTP 400 on YVP /v1/images; default to verse 1.
      expect(toYvpPassageId('Psalm 23'), 'PSA.23.1');
      expect(toYvpPassageId('NotABook 99:1'), isNull);
      expect(toYvpPassageId('1 Cor 13:7-4'), isNull);
      expect(toYvpPassageId(''), isNull);
    });
  });

  group('VerseArtImage', () {
    test(
      'parses response JSON and builds rendition URL preserving query params',
      () {
        final image = VerseArtImage.tryFromJson(
          (sampleResponse['data'] as List).first as Map<String, dynamic>,
        );
        expect(image, isNotNull);
        expect(image!.attribution, '© YouVersion');
        expect(image.passageId, '1CO.13.4-7');
        final cardUri = image.renditionUrl(VerseArtSize.card);
        expect(cardUri.queryParameters['v'], '1');
        expect(cardUri.queryParameters['size'], 'card');
        final fullUri = image.renditionUrl(VerseArtSize.full);
        expect(fullUri.queryParameters['size'], 'full');
      },
    );
  });

  group('YouVersionVerseImageClient', () {
    test('unconfigured client makes zero network calls', () async {
      final adapter = _RecordingAdapter(sampleResponse);
      final client = YouVersionVerseImageClient(
        dio: Dio()..httpClientAdapter = adapter,
        appKey: '',
        proxyBaseUrl: '',
      );

      expect(client.isConfigured, isFalse);
      final results = await client.fetchForReference('John 3:16');
      expect(results, isEmpty);
      expect(adapter.requests, isEmpty);
    });

    test('configured appKey sends X-YVP-App-Key to /v1/images', () async {
      final adapter = _RecordingAdapter(sampleResponse);
      final client = YouVersionVerseImageClient(
        dio: Dio()..httpClientAdapter = adapter,
        appKey: 'test-dev-key-123',
        proxyBaseUrl: '',
      );

      final results = await client.fetchForReference('1 Cor 13:4–7');
      expect(results, hasLength(1));
      expect(adapter.requests, hasLength(1));
      final req = adapter.requests.single;
      expect(req.uri.host, 'api.youversion.com');
      expect(req.uri.path, '/v1/images');
      expect(req.uri.queryParameters['passage_id'], '1CO.13.4-7');
      expect(req.uri.queryParametersAll['language_ranges[]'], ['en']);
      expect(req.headers['X-YVP-App-Key'], 'test-dev-key-123');
    });

    test(
      'configured proxyBaseUrl omits X-YVP-App-Key from client request',
      () async {
        final adapter = _RecordingAdapter(sampleResponse);
        final client = YouVersionVerseImageClient(
          dio: Dio()..httpClientAdapter = adapter,
          appKey: 'should-not-be-sent',
          proxyBaseUrl: 'https://proxy.selahword.app/yvp/',
        );

        final results = await client.fetchForReference('Psalm 23');
        expect(results, hasLength(1));
        final req = adapter.requests.single;
        expect(req.uri.host, 'proxy.selahword.app');
        expect(req.uri.path, '/yvp/images');
        expect(req.uri.queryParameters['passage_id'], 'PSA.23.1');
        expect(req.headers.containsKey('X-YVP-App-Key'), isFalse);
      },
    );
  });
}

import 'package:dio/dio.dart';

import '../constants/bible_canon.dart';

/// Optional local-dev key for YouVersion Platform (`X-YVP-App-Key`).
///
/// Do NOT embed a production key in web builds; prefer [kYvpProxyBaseUrl].
const String kYvpAppKey = String.fromEnvironment(
  'YVP_APP_KEY',
  defaultValue: '',
);

/// Optional edge-proxy base URL that holds `YVP_APP_KEY` server-side.
const String kYvpProxyBaseUrl = String.fromEnvironment(
  'YVP_PROXY_BASE_URL',
  defaultValue: '',
);

/// Rendition sizes supported by YouVersion Platform CDN `image_url?size=...`.
enum VerseArtSize {
  thumb('thumb'),
  card('card'),
  full('full');

  const VerseArtSize(this.queryValue);
  final String queryValue;
}

/// Immutable verse-art record returned by `GET /v1/images`.
class VerseArtImage {
  const VerseArtImage({
    required this.id,
    required this.imageUrl,
    required this.passageId,
    required this.attribution,
    required this.languageTag,
    required this.width,
    required this.height,
    required this.aspectRatio,
  });

  final String id;
  final Uri imageUrl;
  final String passageId;
  final String attribution;
  final String languageTag;
  final int width;
  final int height;
  final double aspectRatio;

  /// Appends or overrides `?size=thumb|card|full` without dropping existing params.
  Uri renditionUrl(VerseArtSize size) => imageUrl.replace(
    queryParameters: {...imageUrl.queryParameters, 'size': size.queryValue},
  );

  static VerseArtImage? tryFromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim() ?? '';
    final rawUrl = json['image_url']?.toString().trim() ?? '';
    final uri = Uri.tryParse(rawUrl);
    if (id.isEmpty || uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return null;
    }
    final width = (json['width'] as num?)?.toInt() ?? 0;
    final height = (json['height'] as num?)?.toInt() ?? 0;
    final ratio =
        (json['aspect_ratio'] as num?)?.toDouble() ??
        (height > 0 ? width / height : 1.0);
    return VerseArtImage(
      id: id,
      imageUrl: uri,
      passageId: json['passage_id']?.toString().trim() ?? '',
      attribution: json['attribution']?.toString().trim() ?? '© YouVersion',
      languageTag: json['language_tag']?.toString().trim() ?? 'en',
      width: width,
      height: height,
      aspectRatio: ratio,
    );
  }
}

/// Converts a Selah reference (`1 Cor 13:4–7`, `John 3:16`, `Psalm 23`) to the
/// USFM `passage_id` expected by YouVersion `GET /v1/images`.
///
/// Chapter-only identifiers return HTTP 400 on `/v1/images`, so a chapter-only
/// reference resolves to verse `1` (e.g. `Psalm 23` -> `PSA.23.1`).
String? toYvpPassageId(String reference) {
  final normalized = reference
      .trim()
      .replaceAll(RegExp(r'[–—−]'), '-')
      .replaceAll(RegExp(r'\s+'), ' ');
  if (normalized.isEmpty) return null;

  final match = RegExp(
    r'^(?<book>.+?)\s+(?<chapter>\d+)(?::(?<start>\d+)(?:\s*-\s*(?<end>\d+))?)?$',
  ).firstMatch(normalized);
  if (match == null) return null;

  final book = BibleCanon.findExactBook(match.namedGroup('book')!);
  if (book == null) return null;

  final chapter = int.tryParse(match.namedGroup('chapter')!);
  if (chapter == null || chapter < 1 || chapter > book.totalChapters) {
    return null;
  }

  final startRaw = match.namedGroup('start');
  final endRaw = match.namedGroup('end');
  final start = startRaw == null ? 1 : int.tryParse(startRaw);
  if (start == null || start < 1) return null;
  if (endRaw != null) {
    final end = int.tryParse(endRaw);
    if (end == null || end < start) return null;
    if (end > start) return '${book.code}.$chapter.$start-$end';
  }
  return '${book.code}.$chapter.$start';
}

/// Client for YouVersion Platform `GET /v1/images` supporting either a
/// server-side proxy (`proxyBaseUrl`) or a local dev `X-YVP-App-Key`.
class YouVersionVerseImageClient {
  YouVersionVerseImageClient({
    Dio? dio,
    this.appKey = kYvpAppKey,
    this.proxyBaseUrl = kYvpProxyBaseUrl,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 6),
               receiveTimeout: const Duration(seconds: 6),
             ),
           );

  static const String apiBaseUrl = 'https://api.youversion.com/v1';

  final Dio _dio;
  final String appKey;
  final String proxyBaseUrl;

  bool get isConfigured =>
      proxyBaseUrl.trim().isNotEmpty ||
      (appKey.trim().isNotEmpty && appKey.trim() != 'REDACTED');

  bool get usesProxy => proxyBaseUrl.trim().isNotEmpty;

  /// Fetches verse-art images matching [reference] (or empty list when
  /// unconfigured, invalid, or unavailable). Never throws for UI callers.
  Future<List<VerseArtImage>> fetchForReference(
    String reference, {
    List<String> languageRanges = const ['en'],
  }) async {
    if (!isConfigured) return const [];
    final passageId = toYvpPassageId(reference);
    if (passageId == null) return const [];

    final base = usesProxy
        ? proxyBaseUrl.trim().replaceAll(RegExp(r'/+$'), '')
        : apiBaseUrl;
    final uri = Uri.parse('$base/images').replace(
      queryParameters: {
        'passage_id': passageId,
        'language_ranges[]': languageRanges,
      },
    );

    try {
      final response = await _dio.getUri<Map<String, dynamic>>(
        uri,
        options: usesProxy
            ? null
            : Options(headers: {'X-YVP-App-Key': appKey.trim()}),
      );
      final data = response.data?['data'];
      if (data is! List) return const [];
      return data
          .whereType<Map<String, dynamic>>()
          .map(VerseArtImage.tryFromJson)
          .whereType<VerseArtImage>()
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }
}

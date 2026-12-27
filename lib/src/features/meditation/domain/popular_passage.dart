enum PopularSortBy { byPlays, byLoops, byRecent }

/// Normalizes a scripture passage reference into a stable Firestore document ID.
///
/// Examples:
/// - "1 Corinthians 13:4–7" -> "1_corinthians_13_4_7"
/// - "1 Cor 13:4-7 (ESV)"   -> "1_corinthians_13_4_7"
/// - "Psalm 23"             -> "psalm_23"
String normalizePopularPassageId(String reference) {
  var cleaned = reference
      .replaceAll(RegExp(r'\s*\([A-Z0-9]+\)\s*$'), '')
      .replaceAll(RegExp(r'[–—−]'), '-')
      .trim()
      .toLowerCase();

  // Expand common short book names so chips and full references share one counter.
  const expansions = <String, String>{
    '1 cor ': '1 corinthians ',
    '2 cor ': '2 corinthians ',
    'ps ': 'psalm ',
    'psa ': 'psalm ',
    'psalms ': 'psalm ',
    'matt ': 'matthew ',
    'phil ': 'philippians ',
    'isa ': 'isaiah ',
    'rom ': 'romans ',
    'lam ': 'lamentations ',
    'jn ': 'john ',
    'gen ': 'genesis ',
    'prov ': 'proverbs ',
    'eph ': 'ephesians ',
    'col ': 'colossians ',
    'heb ': 'hebrews ',
    'jas ': 'james ',
    'rev ': 'revelation ',
  };
  for (final entry in expansions.entries) {
    if (cleaned.startsWith(entry.key)) {
      cleaned = '${entry.value}${cleaned.substring(entry.key.length)}';
      break;
    }
  }

  final slug = cleaned.replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');

  if (slug.length > 64) {
    return slug.substring(0, 64);
  }
  return slug;
}

class PopularPassage {
  final String id;
  final String reference;
  final String title;
  final String theme;
  final int playCount;
  final int loopCount;
  final DateTime? lastPlayedAt;
  final String? bookCode;
  final int? chapterNumber;
  final int? startVerse;
  final int? endVerse;

  const PopularPassage({
    required this.id,
    required this.reference,
    required this.title,
    required this.theme,
    required this.playCount,
    required this.loopCount,
    this.lastPlayedAt,
    this.bookCode,
    this.chapterNumber,
    this.startVerse,
    this.endVerse,
  });

  bool get hasLiveActivity => playCount > 0 || loopCount > 0;

  PopularPassage copyWith({
    String? id,
    String? reference,
    String? title,
    String? theme,
    int? playCount,
    int? loopCount,
    DateTime? lastPlayedAt,
  }) {
    return PopularPassage(
      id: id ?? this.id,
      reference: reference ?? this.reference,
      title: title ?? this.title,
      theme: theme ?? this.theme,
      playCount: playCount ?? this.playCount,
      loopCount: loopCount ?? this.loopCount,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      bookCode: bookCode,
      chapterNumber: chapterNumber,
      startVerse: startVerse,
      endVerse: endVerse,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'reference': reference,
    'title': title,
    'theme': theme,
    'playCount': playCount,
    'loopCount': loopCount,
    'lastPlayedAt': lastPlayedAt?.toIso8601String(),
    'bookCode': bookCode,
    'chapterNumber': chapterNumber,
    'startVerse': startVerse,
    'endVerse': endVerse,
  };

  factory PopularPassage.fromJson(Map<String, dynamic> json) {
    final reference = (json['reference'] as String? ?? '').trim();
    final id = (json['id'] as String?)?.trim();
    return PopularPassage(
      id: (id != null && id.isNotEmpty) ? id : normalizePopularPassageId(reference),
      reference: reference,
      title: json['title'] as String? ?? '',
      theme: json['theme'] as String? ?? 'Scripture',
      playCount: (json['playCount'] as num?)?.toInt() ?? 0,
      loopCount: (json['loopCount'] as num?)?.toInt() ?? 0,
      lastPlayedAt: json['lastPlayedAt'] is String
          ? DateTime.tryParse(json['lastPlayedAt'] as String)
          : null,
      bookCode: json['bookCode'] as String?,
      chapterNumber: (json['chapterNumber'] as num?)?.toInt(),
      startVerse: (json['startVerse'] as num?)?.toInt(),
      endVerse: (json['endVerse'] as num?)?.toInt(),
    );
  }

  /// Parses a Cloud Firestore REST document from `popular_passages/{docId}`.
  /// Enriches known passages with curated title/theme metadata without inventing counts.
  factory PopularPassage.fromFirestoreDocument(Map<String, dynamic> doc) {
    final name = doc['name'] as String? ?? '';
    final docId = name.contains('/') ? name.split('/').last : name;
    final fields = doc['fields'] as Map<String, dynamic>? ?? const {};

    final reference =
        ((fields['reference'] as Map<String, dynamic>?)?['stringValue'] as String? ?? '').trim();
    final playCount =
        int.tryParse(
          ((fields['playCount'] as Map<String, dynamic>?)?['integerValue'] ?? '0').toString(),
        ) ??
        0;
    final loopCount =
        int.tryParse(
          ((fields['loopCount'] as Map<String, dynamic>?)?['integerValue'] ?? '0').toString(),
        ) ??
        0;
    final lastPlayedStr =
        (fields['lastPlayedAt'] as Map<String, dynamic>?)?['timestampValue'] as String?;
    final lastPlayedAt = lastPlayedStr != null ? DateTime.tryParse(lastPlayedStr) : null;

    final normalizedId = docId.isNotEmpty ? docId : normalizePopularPassageId(reference);
    final curated = findSuggestedPassageMetadata(normalizedId);

    return PopularPassage(
      id: normalizedId,
      reference: curated?.reference ?? (reference.isNotEmpty ? reference : normalizedId),
      title: curated?.title ?? '',
      theme: curated?.theme ?? 'Scripture',
      playCount: playCount < 0 ? 0 : playCount,
      loopCount: loopCount < 0 ? 0 : loopCount,
      lastPlayedAt: lastPlayedAt,
      bookCode: curated?.bookCode,
      chapterNumber: curated?.chapterNumber,
      startVerse: curated?.startVerse,
      endVerse: curated?.endVerse,
    );
  }
}

/// Curated contemplative starter suggestions shown ONLY when live community counts
/// are empty or temporarily unavailable offline. All counts are strictly 0 (zero fake numbers).
const List<PopularPassage> kSuggestedPopularPassages = [
  PopularPassage(
    id: '1_corinthians_13_4_7',
    reference: '1 Corinthians 13:4–7',
    title: 'Love is Patient, Love is Kind',
    theme: 'Love',
    playCount: 0,
    loopCount: 0,
    bookCode: '1CO',
    chapterNumber: 13,
    startVerse: 4,
    endVerse: 7,
  ),
  PopularPassage(
    id: 'psalm_23',
    reference: 'Psalm 23',
    title: 'The Lord is My Shepherd',
    theme: 'Comfort',
    playCount: 0,
    loopCount: 0,
    bookCode: 'PSA',
    chapterNumber: 23,
    startVerse: 1,
    endVerse: 6,
  ),
  PopularPassage(
    id: 'matthew_11_28_30',
    reference: 'Matthew 11:28–30',
    title: 'Come to Me and I Will Give You Rest',
    theme: 'Rest',
    playCount: 0,
    loopCount: 0,
    bookCode: 'MAT',
    chapterNumber: 11,
    startVerse: 28,
    endVerse: 30,
  ),
  PopularPassage(
    id: 'philippians_4_6_7',
    reference: 'Philippians 4:6–7',
    title: 'The Peace of God Surpassing Understanding',
    theme: 'Peace',
    playCount: 0,
    loopCount: 0,
    bookCode: 'PHP',
    chapterNumber: 4,
    startVerse: 6,
    endVerse: 7,
  ),
  PopularPassage(
    id: 'isaiah_40_28_31',
    reference: 'Isaiah 40:28–31',
    title: 'They Shall Mount Up with Wings Like Eagles',
    theme: 'Strength',
    playCount: 0,
    loopCount: 0,
    bookCode: 'ISA',
    chapterNumber: 40,
    startVerse: 28,
    endVerse: 31,
  ),
  PopularPassage(
    id: 'romans_8_38_39',
    reference: 'Romans 8:38–39',
    title: 'Nothing Can Separate Us from God\'s Love',
    theme: 'Security',
    playCount: 0,
    loopCount: 0,
    bookCode: 'ROM',
    chapterNumber: 8,
    startVerse: 38,
    endVerse: 39,
  ),
  PopularPassage(
    id: 'john_15_4_5',
    reference: 'John 15:4–5',
    title: 'Abide in Me, as I Also Abide in You',
    theme: 'Stillness',
    playCount: 0,
    loopCount: 0,
    bookCode: 'JHN',
    chapterNumber: 15,
    startVerse: 4,
    endVerse: 5,
  ),
  PopularPassage(
    id: 'lamentations_3_22_24',
    reference: 'Lamentations 3:22–24',
    title: 'His Mercies Are New Every Morning',
    theme: 'Morning',
    playCount: 0,
    loopCount: 0,
    bookCode: 'LAM',
    chapterNumber: 3,
    startVerse: 22,
    endVerse: 24,
  ),
];

/// Looks up curated title/theme metadata for a normalized passage ID, if known.
PopularPassage? findSuggestedPassageMetadata(String normalizedId) {
  for (final passage in kSuggestedPopularPassages) {
    if (passage.id == normalizedId) {
      return passage;
    }
  }
  return null;
}

import 'package:flutter/material.dart';

import '../../../../core/logging/app_logger.dart';
import '../../application/popular_passages_service.dart';
import '../../domain/popular_passage.dart';

class PopularPassagesBottomSheet extends StatefulWidget {
  final ValueChanged<String> onSelectPassage;
  final PopularPassagesService? service;

  const PopularPassagesBottomSheet({super.key, required this.onSelectPassage, this.service});

  @override
  State<PopularPassagesBottomSheet> createState() => _PopularPassagesBottomSheetState();
}

class _PopularPassagesBottomSheetState extends State<PopularPassagesBottomSheet> {
  PopularSortBy _sortBy = PopularSortBy.byPlays;
  late final PopularPassagesService _service;

  bool _isLoading = true;
  PopularPassagesResult _result = const PopularPassagesResult(
    passages: kSuggestedPopularPassages,
    isOfflineOrError: false,
    hasLiveData: false,
  );

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? PopularPassagesService();
    _loadPassages();
  }

  Future<void> _loadPassages() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }
    final result = await _service.fetchPopularPassages(sortBy: _sortBy);
    if (!mounted) return;
    setState(() {
      _result = result;
      _isLoading = false;
    });
  }

  void _cycleSort() {
    final nextSort = switch (_sortBy) {
      PopularSortBy.byPlays => PopularSortBy.byLoops,
      PopularSortBy.byLoops => PopularSortBy.byRecent,
      PopularSortBy.byRecent => PopularSortBy.byPlays,
    };
    setState(() {
      _sortBy = nextSort;
      if (_result.hasLiveData) {
        final resorted = List<PopularPassage>.from(_result.passages);
        PopularPassagesService.sortPassages(resorted, sortBy: nextSort);
        _result = PopularPassagesResult(
          passages: resorted,
          isOfflineOrError: _result.isOfflineOrError,
          hasLiveData: _result.hasLiveData,
        );
      }
    });
  }

  String _sortLabel(PopularSortBy sortBy) {
    return switch (sortBy) {
      PopularSortBy.byPlays => 'Most Played',
      PopularSortBy.byLoops => 'Most Looped',
      PopularSortBy.byRecent => 'Recent',
    };
  }

  String _formatNumber(int n) {
    if (n >= 1000000) {
      return '${(n / 1000000).toStringAsFixed(1)}M';
    }
    if (n >= 1000) {
      final thousands = n ~/ 1000;
      final remainder = (n % 1000).toString().padLeft(3, '0');
      return '$thousands,$remainder';
    }
    return n.toString();
  }

  String _formatStatsLine(PopularPassage passage) {
    if (!passage.hasLiveActivity) {
      return 'Suggested passage';
    }
    final playLabel = passage.playCount == 1
        ? '1 play'
        : '${_formatNumber(passage.playCount)} plays';
    if (passage.loopCount > 0) {
      final loopLabel = passage.loopCount == 1
          ? '1 loop'
          : '${_formatNumber(passage.loopCount)} loops';
      return '$playLabel • $loopLabel';
    }
    return playLabel;
  }

  @override
  Widget build(BuildContext context) {
    final passages = _result.passages;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      decoration: const BoxDecoration(
        color: Color(0xFF1E1B4B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  const Text('🌱', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Popular Passages',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          _result.hasLiveData
                              ? 'Live community listening'
                              : 'Suggested starter passages',
                          style: TextStyle(fontSize: 12, color: Colors.indigo.shade200),
                        ),
                      ],
                    ),
                  ),
                  if (_result.hasLiveData)
                    GestureDetector(
                      onTap: _cycleSort,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.sort_rounded, size: 15, color: Colors.white70),
                            const SizedBox(width: 4),
                            Text(
                              _sortLabel(_sortBy),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Honest status notice when empty or offline (never shows fake counts)
            if (!_isLoading && !_result.hasLiveData)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _result.isOfflineOrError
                            ? Icons.cloud_off_rounded
                            : Icons.auto_awesome_rounded,
                        size: 16,
                        color: Colors.indigo.shade200,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _result.isOfflineOrError
                              ? 'Live counts are unavailable offline. Showing suggested passages.'
                              : 'No community plays recorded yet. Tap any passage below to begin.',
                          style: TextStyle(fontSize: 12, color: Colors.indigo.shade100),
                        ),
                      ),
                      if (_result.isOfflineOrError)
                        TextButton(
                          onPressed: _loadPassages,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Retry',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

            const Divider(color: Colors.white12, height: 1),

            // Passage List
            Flexible(
              child: _isLoading
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator(color: Color(0xFF818CF8))),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      itemCount: passages.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final passage = passages[index];

                        return Material(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              AppLogger.logEvent('select_popular_passage', {
                                'reference': passage.reference,
                                'sort_by': _sortBy.name,
                                'play_count': passage.playCount,
                                'loop_count': passage.loopCount,
                              });
                              Navigator.of(context).pop();
                              widget.onSelectPassage(passage.reference);
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                passage.reference,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF6366F1)
                                                    .withValues(alpha: 0.25),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                passage.theme,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.indigo.shade100,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (passage.title.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            passage.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.white.withValues(alpha: 0.7),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 6),
                                        Text(
                                          _formatStatsLine(passage),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.indigo.shade200,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.play_circle_fill_rounded,
                                    color: Color(0xFF6366F1),
                                    size: 32,
                                  ),
                                ],
                              ),
                            ),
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
}

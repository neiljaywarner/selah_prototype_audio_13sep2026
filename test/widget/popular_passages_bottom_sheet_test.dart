import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/popular_passages_service.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/popular_passage.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/widgets/popular_passages_bottom_sheet.dart';

class _StubPopularPassagesService extends PopularPassagesService {
  final PopularPassagesResult stubResult;

  _StubPopularPassagesService(this.stubResult);

  @override
  Future<PopularPassagesResult> fetchPopularPassages({
    PopularSortBy sortBy = PopularSortBy.byPlays,
    int limit = 30,
  }) async {
    return stubResult;
  }
}

void main() {
  group('PopularPassagesBottomSheet Widget Tests', () {
    testWidgets('displays real live play and loop counts without fake numbers', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final service = _StubPopularPassagesService(
        PopularPassagesResult(
          hasLiveData: true,
          passages: [
            PopularPassage(
              id: '1_corinthians_13_4_7',
              reference: '1 Corinthians 13:4–7',
              title: 'Love is Patient, Love is Kind',
              theme: 'Love',
              playCount: 5,
              loopCount: 2,
              lastPlayedAt: DateTime.utc(2026, 12, 27, 20, 0),
            ),
            PopularPassage(
              id: 'psalm_23',
              reference: 'Psalm 23',
              title: 'The Lord is My Shepherd',
              theme: 'Comfort',
              playCount: 1,
              loopCount: 0,
              lastPlayedAt: DateTime.utc(2026, 12, 27, 19, 0),
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PopularPassagesBottomSheet(service: service, onSelectPassage: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Popular Passages'), findsOneWidget);
      expect(find.text('Live community listening'), findsOneWidget);
      expect(find.text('1 Corinthians 13:4–7'), findsOneWidget);
      expect(find.text('5 plays • 2 loops'), findsOneWidget);
      expect(find.text('1 play'), findsOneWidget);
      expect(find.text('Most Played'), findsOneWidget);
      // Zero legacy fake numbers
      expect(find.textContaining('1,420'), findsNothing);
      expect(find.textContaining('24,300'), findsNothing);
    });

    testWidgets('toggling sort cycles between Most Played, Most Looped, and Recent', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final service = _StubPopularPassagesService(
        PopularPassagesResult(
          hasLiveData: true,
          passages: [
            PopularPassage(
              id: '1_corinthians_13_4_7',
              reference: '1 Corinthians 13:4–7',
              title: 'Love is Patient, Love is Kind',
              theme: 'Love',
              playCount: 10,
              loopCount: 1,
              lastPlayedAt: DateTime.utc(2026, 12, 27, 18, 0),
            ),
            PopularPassage(
              id: 'psalm_23',
              reference: 'Psalm 23',
              title: 'The Lord is My Shepherd',
              theme: 'Comfort',
              playCount: 3,
              loopCount: 9,
              lastPlayedAt: DateTime.utc(2026, 12, 27, 20, 0),
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PopularPassagesBottomSheet(service: service, onSelectPassage: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Most Played'), findsOneWidget);

      await tester.tap(find.text('Most Played'));
      await tester.pumpAndSettle();
      expect(find.text('Most Looped'), findsOneWidget);

      await tester.tap(find.text('Most Looped'));
      await tester.pumpAndSettle();
      expect(find.text('Recent'), findsOneWidget);

      await tester.tap(find.text('Recent'));
      await tester.pumpAndSettle();
      expect(find.text('Most Played'), findsOneWidget);
    });

    testWidgets('offline state shows honest notice and suggested passages with zero fake numbers', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final service = _StubPopularPassagesService(
        const PopularPassagesResult(
          passages: kSuggestedPopularPassages,
          isOfflineOrError: true,
          hasLiveData: false,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PopularPassagesBottomSheet(service: service, onSelectPassage: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('unavailable offline'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Suggested passage'), findsWidgets);
      expect(find.textContaining('meditators'), findsNothing);
    });

    testWidgets('tapping a passage fires onSelectPassage callback with reference', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      String? selectedPassage;
      final service = _StubPopularPassagesService(
        const PopularPassagesResult(passages: kSuggestedPopularPassages, hasLiveData: false),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PopularPassagesBottomSheet(
              service: service,
              onSelectPassage: (ref) => selectedPassage = ref,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Psalm 23'));
      await tester.pumpAndSettle();

      expect(selectedPassage, equals('Psalm 23'));
    });

    testWidgets('reverence guardrails: no competitive rank numbers or badges', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final service = _StubPopularPassagesService(
        const PopularPassagesResult(passages: kSuggestedPopularPassages, hasLiveData: false),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PopularPassagesBottomSheet(service: service, onSelectPassage: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('#1'), findsNothing);
      expect(find.text('Rank 1'), findsNothing);
      expect(find.text('Top Ranked'), findsNothing);
    });
  });
}

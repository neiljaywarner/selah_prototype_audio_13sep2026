import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/youversion/youversion_verse_image.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/widgets/verse_art_background.dart';

void main() {
  final sampleImage = VerseArtImage(
    id: 'img_1',
    imageUrl: Uri.parse(
      'https://cdn.youversion.com/images/base/abc/1080x1920.jpg',
    ),
    passageId: '1CO.13.4-7',
    attribution: '© YouVersion',
    languageTag: 'en',
    width: 1080,
    height: 1920,
    aspectRatio: 0.562,
  );

  testWidgets(
    'renders calm gradient fallback without image or attribution when unconfigured',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: VerseArtBackground(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('1 Cor 13:4-7'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('1 Cor 13:4-7'), findsOneWidget);
      expect(find.byKey(const Key('verse_art_scrim')), findsOneWidget);
      expect(find.byKey(const Key('verse_art_image')), findsNothing);
      expect(find.byKey(const Key('verse_art_attribution')), findsNothing);
    },
  );

  testWidgets(
    'renders network image with requested rendition and required attribution',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VerseArtBackground(
              image: sampleImage,
              size: VerseArtSize.card,
              child: const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Love is patient'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Love is patient'), findsOneWidget);
      final imageWidget = tester.widget<Image>(
        find.byKey(const Key('verse_art_image')),
      );
      final provider = imageWidget.image as NetworkImage;
      expect(Uri.parse(provider.url).queryParameters['size'], 'card');
      expect(find.byKey(const Key('verse_art_attribution')), findsOneWidget);
      expect(find.text('© YouVersion'), findsOneWidget);
    },
  );
}

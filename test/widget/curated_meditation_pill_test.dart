import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/app.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/'
    'chapter_player_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/passage_share.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async => 1,
    );
  });

  Future<ProviderContainer> pumpSelah(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SelahApp(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(SelahApp)));
  }

  Future<void> openShared(WidgetTester tester, ProviderContainer container, String ref) async {
    final passage = PassageShareLink.tryParse(ref);
    expect(passage, isNotNull, reason: 'Expected $ref to parse as a shared passage');
    container.read(chapterPlayerProvider.notifier).presentSharedPassage(passage!);
    await tester.pumpAndSettle();
  }

  testWidgets('curated excerpt shows the Curated Selah Meditation pill', (tester) async {
    final container = await pumpSelah(tester);
    await openShared(tester, container, '1 Cor 13:4-7');

    expect(find.text('Curated Selah Meditation'), findsOneWidget);
    expect(container.read(chapterPlayerProvider).activeExcerpt?.startVerse, 4);
    expect(container.read(chapterPlayerProvider).activeExcerpt?.endVerse, 7);
  });

  testWidgets('Psalm 62:1-2 curated excerpt shows the pill', (tester) async {
    final container = await pumpSelah(tester);
    await openShared(tester, container, 'Psalm 62:1-2');

    expect(find.text('Curated Selah Meditation'), findsOneWidget);
  });

  testWidgets('non-curated range in a curated chapter does not show the pill', (tester) async {
    final container = await pumpSelah(tester);
    await openShared(tester, container, 'Psalm 62:5-7');

    expect(find.text('Psalm 62:5-7'), findsWidgets);
    expect(find.text('Curated Selah Meditation'), findsNothing);
    expect(container.read(chapterPlayerProvider).activeExcerpt?.startVerse, 5);
    expect(container.read(chapterPlayerProvider).activeExcerpt?.endVerse, 7);
  });

  testWidgets('shared range in a non-curated chapter does not show the pill', (tester) async {
    final container = await pumpSelah(tester);
    await openShared(tester, container, 'John 16:32-33');

    expect(find.text('John 16:32-33'), findsWidgets);
    expect(find.text('Curated Selah Meditation'), findsNothing);
    expect(container.read(chapterPlayerProvider).activeExcerpt?.startVerse, 32);
    expect(container.read(chapterPlayerProvider).activeExcerpt?.endVerse, 33);
  });
}

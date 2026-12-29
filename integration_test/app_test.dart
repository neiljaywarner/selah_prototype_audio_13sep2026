import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/app.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/widgets/emoji_feedback_dialog.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/widgets/passage_timing_feedback_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpSelahApp(WidgetTester tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SelahApp(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
  }

  testWidgets(
    'Selah core experience: launches, searches passage picker, switches Focus Mode, and opens Settings',
    (tester) async {
      await pumpSelahApp(tester);

      // 1. Verify header branding and default calm mode
      expect(find.text('SELAH'), findsOneWidget);
      expect(find.textContaining('Scripture Audio Meditation'), findsOneWidget);
      expect(find.textContaining('Human Narrator'), findsOneWidget);

      // 2. Open tucked passage picker and search for John / Jonah
      await tester.tap(find.byKey(const Key('open_passage_picker')));
      await tester.pumpAndSettle();
      final searchField = find.byKey(const Key('passage_search_field'));
      expect(searchField, findsOneWidget);

      await tester.enterText(searchField, 'Jn');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('John 1'), findsWidgets);
      expect(find.text('Jonah 1'), findsWidgets);

      await tester.tap(find.byTooltip('Close passage picker'));
      await tester.pumpAndSettle();

      // 3. Switch Focus Mode to Memorize-first and back to Meditate-first
      await tester.tap(find.byKey(const Key('focus_mode_memorize')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('memorize_practice_panel')), findsOneWidget);

      await tester.tap(find.byKey(const Key('focus_mode_meditate')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('memorize_practice_panel')), findsNothing);

      // 4. Open Settings modal and close it
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Meditation Settings'), findsOneWidget);
      expect(find.textContaining('BIBLE TRANSLATION'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.text('Meditation Settings'), findsNothing);
    },
  );

  testWidgets('1 Corinthians 13:4-7 passage meditation & timing feedback bar', (tester) async {
    await pumpSelahApp(tester);

    final cor13Chip = find.textContaining('1 Cor 13:4');
    expect(cor13Chip, findsWidgets);
    await tester.tap(cor13Chip.first);
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.textContaining('Love is patient'), findsOneWidget);
    expect(find.byType(PassageTimingFeedbackBar), findsOneWidget);
  });

  testWidgets('Prayer & Feedback streamlined flow from AppBar More Options', (tester) async {
    await pumpSelahApp(tester);

    final moreOptions = find.byIcon(Icons.more_vert_rounded);
    if (moreOptions.evaluate().isNotEmpty) {
      await tester.tap(moreOptions);
      await tester.pumpAndSettle();

      final feedbackItem = find.text('Prayer & Feedback');
      expect(feedbackItem, findsOneWidget);
      await tester.tap(feedbackItem);
      await tester.pumpAndSettle();

      expect(find.byType(EmojiFeedbackDialog), findsOneWidget);
      expect(find.text('HOW IS YOUR MEDITATION EXPERIENCE?'), findsOneWidget);
      expect(find.text('Loving it!'), findsOneWidget);
      expect(find.text('Suggestion'), findsOneWidget);
      expect(find.text('Needs work'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.byType(EmojiFeedbackDialog), findsNothing);
    }
  });
}

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/app.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';

class _WipEnabledNotifier extends WorkInProgressFeaturesNotifier {
  @override
  bool build() => true;
}

void main() {
  testWidgets('SelahApp v0.2 UI smoke test renders all essential components', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [workInProgressFeaturesProvider.overrideWith(_WipEnabledNotifier.new)],
        child: const SelahApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Title & Subtitle
    expect(find.text('SELAH'), findsOneWidget);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1)!;
    expect(find.text('Scripture Audio Meditation v$version'), findsOneWidget);
    expect(find.text('Scripture Audio Meditation v0.4.1'), findsNothing);

    // Verify Action Icons
    expect(find.byIcon(Icons.how_to_vote_rounded), findsOneWidget);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
    expect(find.byKey(const Key('open_passage_picker')), findsOneWidget);
    expect(find.byKey(const Key('docked_player_bar')), findsOneWidget);

    // Verify Audio Mode Pill
    expect(find.textContaining('Human Narrator'), findsOneWidget);

    // Search and book browse live in the tucked passage picker.
    await tester.tap(find.byKey(const Key('open_passage_picker')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.menu_book_rounded), findsOneWidget);
    final searchField = find.byKey(const Key('passage_search_field'));
    expect(searchField, findsOneWidget);

    await tester.enterText(searchField, 'Jn');
    await tester.pump();

    // Autocomplete chips for John and Jonah should appear (may have >1 text widget per chip)
    expect(find.text('John 1'), findsWidgets);
    expect(find.text('Jonah 1'), findsWidgets);

    await tester.tap(find.byTooltip('Close passage picker'));
    await tester.pumpAndSettle();

    // Tap Feature Voting Button and verify bottom sheet appears
    await tester.tap(find.byIcon(Icons.how_to_vote_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Feature Roadmap & Feedback'), findsOneWidget);
    expect(find.text('COMMUNITY FEATURE VOTING'), findsOneWidget);
  });
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/esv/esv_api_client.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/esv/esv_passage_policy.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/presentation/widgets/settings_bottom_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('experimental narrator switch exposes title and subtitle to screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            esvApiClientProvider.overrideWithValue(EsvApiClient(apiKey: 'test-esv-key')),
          ],
          child: const MaterialApp(home: Scaffold(body: SettingsBottomSheet())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Preview: API.Bible narrator translations'), findsOneWidget);
      expect(find.textContaining('Turn off to stay on ESV passage text only'), findsOneWidget);

      final switchFinder = find.byKey(const Key('settings_experimental_narrator_switch'));
      expect(switchFinder, findsOneWidget);
      final semantics = tester.getSemantics(switchFinder);
      final spoken = '${semantics.label} ${semantics.hint} ${semantics.value}';
      expect(spoken, contains('Preview: API.Bible narrator translations'));
      expect(spoken, contains('Experimental BSB / WEB / NIV human audio'));
      expect(spoken, contains('Turn off to stay on ESV passage text only'));
      expect(semantics.hint, contains('Turn off to stay on ESV passage text only'));
      expect(semantics.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    } finally {
      handle.dispose();
    }
  });
}

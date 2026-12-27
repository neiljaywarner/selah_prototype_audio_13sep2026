import 'dart:ui' show Tristate;

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/app.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/esv/esv_api_client.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/esv/esv_passage_policy.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async => 1,
    );
  });

  testWidgets('experimental narrator switch exposes its title and toggles', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            esvApiClientProvider.overrideWithValue(
              EsvApiClient(apiKey: 'test-esv-key', dio: Dio()),
            ),
          ],
          child: const SelahApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      const switchLabel = 'Preview: API.Bible narrator translations';
      expect(find.text(switchLabel), findsOneWidget);
      expect(find.bySemanticsLabel(switchLabel), findsOneWidget);

      final switchSemantics = tester.getSemantics(find.bySemanticsLabel(switchLabel));
      expect(switchSemantics.label, switchLabel);
      expect(switchSemantics.flagsCollection.isToggled, Tristate.isFalse);

      final container = ProviderScope.containerOf(tester.element(find.byType(SelahApp)));
      expect(container.read(experimentalApiBibleNarratorProvider), isFalse);
      expect(find.text('BSB'), findsNothing);

      await tester.tap(find.bySemanticsLabel(switchLabel));
      await tester.pumpAndSettle();

      expect(container.read(experimentalApiBibleNarratorProvider), isTrue);
      expect(find.text('BSB'), findsWidgets);
      final toggledOn = tester.getSemantics(find.bySemanticsLabel(switchLabel));
      expect(toggledOn.flagsCollection.isToggled, Tristate.isTrue);

      await tester.tap(find.bySemanticsLabel(switchLabel));
      await tester.pumpAndSettle();

      expect(container.read(experimentalApiBibleNarratorProvider), isFalse);
      expect(find.text('BSB'), findsNothing);
    } finally {
      handle.dispose();
    }
  });
}

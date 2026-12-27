import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/application/focus_mode_notifier.dart';
import 'package:selah_prototype_audio_13sep2026/src/features/meditation/domain/focus_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Focus Mode defaults to Meditate-first when nothing is stored',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = UserPreferences(prefs);

      expect(store.focusMode, FocusMode.meditateFirst);
    },
  );

  test('Focus Mode persists Memorize-first across a reload', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = UserPreferences(prefs);

    expect(await store.saveFocusMode(FocusMode.memorizeFirst), isTrue);

    final reloaded = UserPreferences(await SharedPreferences.getInstance());
    expect(reloaded.focusMode, FocusMode.memorizeFirst);
  });

  test(
    'unknown stored Focus Mode values fall back to Meditate-first',
    () async {
      SharedPreferences.setMockInitialValues({
        UserPreferences.focusModeKey: 'not-a-real-mode',
      });
      final store = UserPreferences(await SharedPreferences.getInstance());
      expect(store.focusMode, FocusMode.meditateFirst);
    },
  );

  test('FocusModeNotifier reads persisted Memorize-first on build', () async {
    SharedPreferences.setMockInitialValues({
      UserPreferences.focusModeKey: FocusMode.memorizeFirst.name,
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    expect(container.read(focusModeProvider), FocusMode.memorizeFirst);
  });

  test(
    'FocusModeNotifier writes the chosen mode to SharedPreferences',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await container
          .read(focusModeProvider.notifier)
          .setMode(FocusMode.memorizeFirst);

      expect(container.read(focusModeProvider), FocusMode.memorizeFirst);
      expect(
        prefs.getString(UserPreferences.focusModeKey),
        FocusMode.memorizeFirst.name,
      );
    },
  );

  test('Memorize-first audio defaults loop the passage with no silent gap', () {
    expect(FocusMode.memorizeFirst.defaultRepetitions, -1);
    expect(FocusMode.memorizeFirst.defaultPauseGapSeconds, 0);
  });

  test('Meditate-first audio defaults keep the calm 3x loop and 4s gap', () {
    expect(FocusMode.meditateFirst.defaultRepetitions, 3);
    expect(FocusMode.meditateFirst.defaultPauseGapSeconds, 4);
  });

  test('saveFocusMode returns false and reloads when the write fails', () async {
    SharedPreferences.setMockInitialValues({
      UserPreferences.focusModeKey: FocusMode.meditateFirst.name,
    });
    final prefs = await SharedPreferences.getInstance();
    final store = UserPreferences(prefs, null, (_, _) async => false);

    expect(await store.saveFocusMode(FocusMode.memorizeFirst), isFalse);
    expect(store.focusMode, FocusMode.meditateFirst);
  });

  test('saveFocusMode reloads preferences when setString throws', () async {
    SharedPreferences.setMockInitialValues({
      UserPreferences.focusModeKey: FocusMode.meditateFirst.name,
    });
    final prefs = await SharedPreferences.getInstance();
    final store = UserPreferences(prefs, null, (_, _) async {
      throw StateError('disk full');
    });

    SharedPreferences.setMockInitialValues({
      UserPreferences.focusModeKey: FocusMode.memorizeFirst.name,
    });
    expect(store.focusMode, FocusMode.meditateFirst);

    await expectLater(
      store.saveFocusMode(FocusMode.memorizeFirst),
      throwsStateError,
    );
    expect(store.focusMode, FocusMode.memorizeFirst);
  });
}

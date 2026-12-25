import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selah_prototype_audio_13sep2026/src/app.dart';
import 'package:selah_prototype_audio_13sep2026/src/core/preferences/user_preferences.dart';

class _WipEnabledNotifier extends WorkInProgressFeaturesNotifier {
  @override
  bool build() => true;
}

void main() {
  Future<void> pumpSelah(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          workInProgressFeaturesProvider.overrideWith(_WipEnabledNotifier.new),
        ],
        child: const SelahApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('narrator chip semantics announce Human Narrator without emoji', (
    tester,
  ) async {
    await pumpSelah(tester);
    final handle = tester.ensureSemantics();

    expect(find.textContaining('Human Narrator'), findsOneWidget);

    final narrator = find.bySemanticsLabel('Human Narrator');
    expect(narrator, findsOneWidget);

    final node = tester.getSemantics(narrator);
    expect(node.label, 'Human Narrator');
    expect(node.label, isNot(contains('🎙')));
    expect(_containsEmoji(node.label), isFalse);
    handle.dispose();
  });

  testWidgets('range chips announce verse spans without en-dash noise', (
    tester,
  ) async {
    await pumpSelah(tester);
    final handle = tester.ensureSemantics();

    expect(_passageChip('1 Cor 13:4–7'), findsOneWidget);
    expect(find.bySemanticsLabel('1 Cor 13:4 to 7'), findsOneWidget);

    final node = tester.getSemantics(find.bySemanticsLabel('1 Cor 13:4 to 7'));
    expect(node.label, '1 Cor 13:4 to 7');
    expect(node.label, isNot(contains('–')));
    expect(_containsEmoji(node.label), isFalse);
    handle.dispose();
  });
}

Finder _passageChip(String label) {
  return find.byWidgetPredicate((widget) {
    if (widget is! Text || widget.data != label) return false;
    return widget.style?.fontSize == 12;
  });
}

bool _containsEmoji(String value) {
  return value.runes.any((rune) {
    return (rune >= 0x1F300 && rune <= 0x1FAFF) ||
        (rune >= 0x2600 && rune <= 0x27BF);
  });
}

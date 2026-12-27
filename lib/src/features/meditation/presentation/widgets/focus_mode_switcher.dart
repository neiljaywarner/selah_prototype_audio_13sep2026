import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/focus_mode_notifier.dart';
import '../../domain/focus_mode.dart';

/// Compact Meditate-first / Memorize-first control for the player and Settings.
class FocusModeSwitcher extends ConsumerWidget {
  const FocusModeSwitcher({
    super.key,
    this.compact = false,
    this.meditateKey = const Key('focus_mode_meditate'),
    this.memorizeKey = const Key('focus_mode_memorize'),
  });

  final bool compact;
  final Key meditateKey;
  final Key memorizeKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(focusModeProvider);

    return Semantics(
      container: true,
      label: 'Focus Mode, ${mode.label}',
      child: Column(
        key: compact
            ? const Key('focus_mode_switcher')
            : const Key('settings_focus_mode_switcher'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!compact) ...[
            const Text(
              'FOCUS MODE',
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFF6366F1),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFF0F0E26),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                _FocusModeChip(
                  key: meditateKey,
                  label: FocusMode.meditateFirst.label,
                  selected: mode.isMeditateFirst,
                  onTap: () => ref
                      .read(focusModeProvider.notifier)
                      .setMode(FocusMode.meditateFirst),
                ),
                _FocusModeChip(
                  key: memorizeKey,
                  label: FocusMode.memorizeFirst.label,
                  selected: mode.isMemorizeFirst,
                  onTap: () => ref
                      .read(focusModeProvider.notifier)
                      .setMode(FocusMode.memorizeFirst),
                ),
              ],
            ),
          ),
          if (!compact) ...[
            const SizedBox(height: 6),
            Text(
              mode.description,
              style: const TextStyle(fontSize: 11, color: Colors.white54),
            ),
          ],
        ],
      ),
    );
  }
}

class _FocusModeChip extends StatelessWidget {
  const _FocusModeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF6366F1) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: selected ? Colors.white : Colors.white60,
            ),
          ),
        ),
      ),
    );
  }
}

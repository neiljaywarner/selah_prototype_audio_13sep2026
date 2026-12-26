import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/memorize_text.dart';

/// Silent recall controls shown on the passage when Memorize-first is active.
class MemorizePracticePanel extends StatefulWidget {
  const MemorizePracticePanel({super.key, required this.scriptureText});

  final String scriptureText;

  @override
  State<MemorizePracticePanel> createState() => _MemorizePracticePanelState();
}

class _MemorizePracticePanelState extends State<MemorizePracticePanel> {
  MemorizeRevealLevel _level = MemorizeRevealLevel.full;

  @override
  void didUpdateWidget(covariant MemorizePracticePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scriptureText != widget.scriptureText) {
      _level = MemorizeRevealLevel.full;
    }
  }

  @override
  Widget build(BuildContext context) {
    final display = maskScriptureForMemorize(widget.scriptureText, _level);

    return SingleChildScrollView(
      key: const Key('memorize_practice_panel'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Memorize this passage',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFFFBBF24),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              _RevealChip(
                key: const Key('memorize_reveal_full'),
                label: 'Full text',
                selected: _level == MemorizeRevealLevel.full,
                onTap: () => setState(() => _level = MemorizeRevealLevel.full),
              ),
              _RevealChip(
                key: const Key('memorize_reveal_first_letters'),
                label: 'First letters',
                selected: _level == MemorizeRevealLevel.firstLetters,
                onTap: () =>
                    setState(() => _level = MemorizeRevealLevel.firstLetters),
              ),
              _RevealChip(
                key: const Key('memorize_reveal_hidden'),
                label: 'Hide words',
                selected: _level == MemorizeRevealLevel.hidden,
                onTap: () =>
                    setState(() => _level = MemorizeRevealLevel.hidden),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            display,
            textAlign: TextAlign.center,
            style: GoogleFonts.newsreader(
              fontSize: 16,
              height: 1.5,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

class _RevealChip extends StatelessWidget {
  const _RevealChip({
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFFBBF24).withValues(alpha: 0.2)
              : const Color(0xFF1E1B4B),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? const Color(0xFFFBBF24) : Colors.white12,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: selected ? const Color(0xFFFBBF24) : Colors.white70,
          ),
        ),
      ),
    );
  }
}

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
    final compact = MediaQuery.sizeOf(context).width <= 430;
    final fontSize = compact ? 15.0 : 16.0;
    const lineHeightFactor = 1.45;
    final lineHeight = fontSize * lineHeightFactor;
    final visibleLines = compact ? 2 : 6;

    final panel = Column(
      key: const Key('memorize_practice_panel'),
      mainAxisSize: MainAxisSize.min,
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
        SizedBox(height: compact ? 6 : 8),
        Row(
          children: [
            Expanded(
              child: _RevealChip(
                key: const Key('memorize_reveal_full'),
                label: 'Full text',
                selected: _level == MemorizeRevealLevel.full,
                onTap: () => setState(() => _level = MemorizeRevealLevel.full),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _RevealChip(
                key: const Key('memorize_reveal_first_letters'),
                label: 'First letters',
                selected: _level == MemorizeRevealLevel.firstLetters,
                onTap: () => setState(() => _level = MemorizeRevealLevel.firstLetters),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _RevealChip(
                key: const Key('memorize_reveal_hidden'),
                label: 'Hide words',
                selected: _level == MemorizeRevealLevel.hidden,
                onTap: () => setState(() => _level = MemorizeRevealLevel.hidden),
              ),
            ),
          ],
        ),
        SizedBox(height: compact ? 8 : 10),
        SizedBox(
          height: lineHeight * visibleLines,
          child: ShaderMask(
            key: const Key('memorize_passage_fade'),
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) {
              return const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Colors.white, Colors.transparent],
                stops: [0.0, 0.82, 1.0],
              ).createShader(rect);
            },
            child: SingleChildScrollView(
              padding: EdgeInsets.only(bottom: lineHeight),
              child: Text(
                display,
                textAlign: TextAlign.center,
                style: GoogleFonts.newsreader(
                  fontSize: fontSize,
                  height: lineHeightFactor,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedHeight) return panel;
        return SingleChildScrollView(child: panel);
      },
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
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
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
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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

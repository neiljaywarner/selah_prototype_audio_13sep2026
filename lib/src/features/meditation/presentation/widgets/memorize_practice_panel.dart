import 'package:material_ui/material_ui.dart';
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
    final fontSize = compact ? 18.0 : 20.0;
    const lineHeightFactor = 1.55;
    final textStyle = GoogleFonts.newsreader(
      fontSize: fontSize,
      height: lineHeightFactor,
      color: Colors.white.withValues(alpha: 0.92),
    );
    final linePainter = TextPainter(
      text: TextSpan(text: 'A', style: textStyle),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final snappedLineHeight = linePainter.preferredLineHeight;
    linePainter.dispose();

    final revealStrip = Row(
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
    );

    Widget scriptureViewport({required double maxHeight, required bool fill}) {
      final visibleLines = fill ? (maxHeight / snappedLineHeight).floor().clamp(1, 40) : 6;
      final viewportHeight = visibleLines * snappedLineHeight;
      final fade = ShaderMask(
        key: const Key('memorize_passage_fade'),
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) {
          return const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Colors.white, Colors.transparent],
            stops: [0.0, 0.88, 1.0],
          ).createShader(rect);
        },
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: snappedLineHeight),
          child: Text(display, textAlign: TextAlign.center, style: textStyle),
        ),
      );
      if (!fill) {
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: viewportHeight),
          child: fade,
        );
      }
      final upper = maxHeight.isFinite && maxHeight > 0 ? maxHeight : 0.0;
      final height = upper <= 0 ? 0.0 : viewportHeight.clamp(0.0, upper);
      return Align(
        alignment: Alignment.topCenter,
        child: SizedBox(height: height, child: fade),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Expanded parents give tight constraints. Loose parents should shrink
        // to the text instead of filling the screen.
        final fill =
            constraints.hasBoundedHeight &&
            constraints.maxHeight.isFinite &&
            constraints.minHeight >= constraints.maxHeight - 0.5;
        final revealHeight = 32.0;
        final gap = compact ? 6.0 : 8.0;
        final rawRemaining = constraints.maxHeight - revealHeight - gap;
        final maxHeight = constraints.maxHeight.isFinite && constraints.maxHeight > 0
            ? constraints.maxHeight
            : 0.0;
        final remaining = fill ? rawRemaining.clamp(0.0, maxHeight) : snappedLineHeight * 6;

        return Column(
          key: const Key('memorize_practice_panel'),
          mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            revealStrip,
            SizedBox(height: gap),
            if (fill)
              Expanded(child: scriptureViewport(maxHeight: remaining, fill: true))
            else
              scriptureViewport(maxHeight: remaining, fill: false),
          ],
        );
      },
    );
  }
}

class _RevealChip extends StatelessWidget {
  const _RevealChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFFBBF24).withValues(alpha: 0.2)
              : const Color(0xFF1E1B4B),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? const Color(0xFFFBBF24) : Colors.white12),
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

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
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final unscaledLineHeight = fontSize * lineHeightFactor;
    final scaledLineHeight =
        MediaQuery.textScalerOf(context).scale(fontSize) * lineHeightFactor;
    final visibleLines = compact ? 2 : 6;
    final preferredPassageHeight = textScale <= 1.0
        ? unscaledLineHeight * visibleLines
        : scaledLineHeight * visibleLines;
    final tightenForScale = compact && textScale > 1.0;
    final passageLineExtent = scaledLineHeight.ceilToDouble();

    final header = <Widget>[
      MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: tightenForScale
              ? TextScaler.noScaling
              : MediaQuery.textScalerOf(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Memorize this passage',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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
                    onTap: () =>
                        setState(() => _level = MemorizeRevealLevel.full),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _RevealChip(
                    key: const Key('memorize_reveal_first_letters'),
                    label: 'First letters',
                    selected: _level == MemorizeRevealLevel.firstLetters,
                    onTap: () => setState(
                      () => _level = MemorizeRevealLevel.firstLetters,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _RevealChip(
                    key: const Key('memorize_reveal_hidden'),
                    label: 'Hide words',
                    selected: _level == MemorizeRevealLevel.hidden,
                    onTap: () =>
                        setState(() => _level = MemorizeRevealLevel.hidden),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      SizedBox(height: compact ? 8 : 10),
    ];

    final passage = _PassageViewport(
      display: display,
      fontSize: fontSize,
      lineHeightFactor: lineHeightFactor,
      scaledLineHeight: scaledLineHeight,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final passageHeight = constraints.hasBoundedHeight && tightenForScale
            ? passageLineExtent
            : preferredPassageHeight;

        return Column(
          key: const Key('memorize_practice_panel'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...header,
            SizedBox(height: passageHeight, child: passage),
          ],
        );
      },
    );
  }
}

class _PassageViewport extends StatelessWidget {
  const _PassageViewport({
    required this.display,
    required this.fontSize,
    required this.lineHeightFactor,
    required this.scaledLineHeight,
  });

  final String display;
  final double fontSize;
  final double lineHeightFactor;
  final double scaledLineHeight;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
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
        padding: EdgeInsets.only(bottom: scaledLineHeight),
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
    );
  }
}

class _RevealChip extends StatefulWidget {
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
  State<_RevealChip> createState() => _RevealChipState();
}

class _RevealChipState extends State<_RevealChip> {
  bool _showFocusHighlight = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (show) {
          if (_showFocusHighlight == show) return;
          setState(() => _showFocusHighlight = show);
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: widget.selected
                  ? const Color(0xFFFBBF24).withValues(alpha: 0.2)
                  : const Color(0xFF1E1B4B),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _showFocusHighlight
                    ? const Color(0xFFFDE68A)
                    : widget.selected
                    ? const Color(0xFFFBBF24)
                    : Colors.white12,
              ),
            ),
            child: Text(
              widget.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: widget.selected
                    ? const Color(0xFFFBBF24)
                    : Colors.white70,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/youversion/youversion_verse_image.dart';

/// Contemplative backdrop for **Memorize** and **Share** passage cards.
///
/// Renders YouVersion verse art with a darkening scrim for legible scripture
/// overlay and the required attribution pill. Falls back smoothly to Selah's
/// calm indigo/amber gradient when [image] is null, offline, or unconfigured.
class VerseArtBackground extends StatelessWidget {
  const VerseArtBackground({
    super.key,
    required this.child,
    this.image,
    this.size = VerseArtSize.card,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.scrimOpacity = 0.56,
  });

  final Widget child;
  final VerseArtImage? image;
  final VerseArtSize size;
  final BorderRadius borderRadius;
  final double scrimOpacity;

  @override
  Widget build(BuildContext context) {
    final activeImage = image;
    return ClipRRect(
      borderRadius: borderRadius,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E1B4B), Color(0xFF0F172A), Color(0xFF312E81)],
          ),
        ),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            if (activeImage != null)
              Positioned.fill(
                child: Image.network(
                  activeImage.renditionUrl(size).toString(),
                  key: const Key('verse_art_image'),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                key: const Key('verse_art_scrim'),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: scrimOpacity * 0.65),
                      Colors.black.withValues(alpha: scrimOpacity),
                    ],
                  ),
                ),
              ),
            ),
            child,
            if (activeImage != null && activeImage.attribution.isNotEmpty)
              Positioned(
                right: 10,
                bottom: 8,
                child: Semantics(
                  label: 'Image credit: ${activeImage.attribution}',
                  child: Container(
                    key: const Key('verse_art_attribution'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      activeImage.attribution,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

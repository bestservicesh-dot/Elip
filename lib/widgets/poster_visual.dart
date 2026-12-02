import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/ui_helpers.dart';
import '../models/poster.dart';

/// Visuel d'affiche généré (mode démo, aucun réseau requis).
/// En production, remplacer par `Image.network(poster.imageUrl)`.
class PosterVisual extends StatelessWidget {
  const PosterVisual({
    super.key,
    required this.poster,
    this.height = 150,
    this.showWatermark = false,
    this.watermarkText = '',
    this.compact = false,
    this.borderRadius = 16,
  });

  final Poster poster;
  final double height;
  final bool showWatermark;
  final String watermarkText;
  final bool compact;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final List<Color> colors = AppColors.posterGradients[poster.gradientIndex % AppColors.posterGradients.length];
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                height: 120,
                width: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: alpha(Colors.white, 0.12),
                ),
              ),
            ),
            Positioned(
              right: 24,
              bottom: -40,
              child: Container(
                height: 90,
                width: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: alpha(Colors.white, 0.09),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(compact ? 10 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: alpha(Colors.white, 0.22),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      poster.category.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        poster.title,
                        maxLines: compact ? 2 : 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 11 : 15,
                          height: 1.15,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.2,
                        ),
                      ),
                      if (!compact) ...[
                        const SizedBox(height: 3),
                        Text(
                          poster.advertiser,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: alpha(Colors.white, 0.85),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (!compact)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        poster.cta,
                        style: TextStyle(
                          color: colors.first,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (showWatermark && watermarkText.isNotEmpty)
              Positioned(
                right: 8,
                top: 8,
                child: Text(
                  watermarkText,
                  style: TextStyle(
                    color: alpha(Colors.white, 0.55),
                    fontSize: 7,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Vignette carrée pour les listes compactes.
class PosterThumb extends StatelessWidget {
  const PosterThumb({super.key, required this.poster, this.size = 58});

  final Poster poster;
  final double size;

  @override
  Widget build(BuildContext context) {
    final List<Color> colors = AppColors.posterGradients[poster.gradientIndex % AppColors.posterGradients.length];
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: size,
        width: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        padding: const EdgeInsets.all(6),
        alignment: Alignment.bottomLeft,
        child: Text(
          poster.title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 7.5,
            height: 1.1,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

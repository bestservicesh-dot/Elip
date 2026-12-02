import 'package:flutter/material.dart';

/// Applique une opacité à une couleur sans dépendre d'API dépréciées
/// (compatible avec toutes les versions récentes de Flutter).
Color alpha(Color color, double opacity) {
  final double clamped = opacity.clamp(0.0, 1.0);
  return color.withAlpha((clamped * 255).round());
}

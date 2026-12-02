import 'package:flutter/material.dart';

/// Palette officielle EliP — Bleu royal / Orange / Blanc.
class AppColors {
  AppColors._();

  // Marque
  static const Color primary = Color(0xFF1233C4);
  static const Color primaryDark = Color(0xFF0A1E7A);
  static const Color primaryLight = Color(0xFF3D5CFF);
  static const Color orange = Color(0xFFF97316);
  static const Color orangeDark = Color(0xFFD95F02);
  static const Color orangeSoft = Color(0xFFFFE9D6);

  // Surfaces claires
  static const Color lightBg = Color(0xFFF4F6FC);
  static const Color lightCard = Colors.white;
  static const Color lightBorder = Color(0xFFE3E8F4);

  // Surfaces sombres
  static const Color darkBg = Color(0xFF080D1E);
  static const Color darkCard = Color(0xFF131B35);
  static const Color darkBorder = Color(0xFF23305A);

  // Sémantique
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF2563EB);
  static const Color infoSoft = Color(0xFFDBEAFE);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFF94A3B8);

  // Dégradés
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1B3FE0), Color(0xFF0A1E7A)],
  );

  static const LinearGradient orangeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF9A3D), Color(0xFFF97316)],
  );

  /// Dégradés utilisés pour simuler les visuels d'affiches en mode démo.
  static const List<List<Color>> posterGradients = [
    [Color(0xFF1233C4), Color(0xFF3D5CFF)],
    [Color(0xFFF97316), Color(0xFFD95F02)],
    [Color(0xFF0F766E), Color(0xFF14B8A6)],
    [Color(0xFF7C3AED), Color(0xFFA855F7)],
    [Color(0xFFB91C1C), Color(0xFFEF4444)],
    [Color(0xFF0369A1), Color(0xFF0EA5E9)],
  ];
}

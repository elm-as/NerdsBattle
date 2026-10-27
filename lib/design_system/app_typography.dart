import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Polices embarquées (aucun téléchargement au runtime) :
/// Archivo pour le texte, JetBrains Mono pour chiffres, scores et XP.
abstract final class AppTypography {
  static const textFamily = 'Archivo';
  static const numberFamily = 'JetBrainsMono';

  static const _tabular = [FontFeature.tabularFigures()];

  static const display = TextStyle(
    fontFamily: textFamily,
    fontSize: 30,
    height: 1.05,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    color: AppPalette.ink,
  );

  static const title = TextStyle(
    fontFamily: textFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: AppPalette.ink,
  );

  static const body = TextStyle(
    fontFamily: textFamily,
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: AppPalette.inkSoft,
  );

  static const label = TextStyle(
    fontFamily: textFamily,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.1,
    color: AppPalette.inkMute,
  );

  static const button = TextStyle(
    fontFamily: textFamily,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.2,
  );

  static const number = TextStyle(
    fontFamily: numberFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppPalette.ink,
    fontFeatures: _tabular,
  );
}

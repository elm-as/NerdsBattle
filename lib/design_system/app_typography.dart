import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Polices embarquées (aucun téléchargement au runtime) :
/// Archivo pour le texte, JetBrains Mono (chiffres tabulaires) pour scores, Elo et XP.
abstract final class AppTypography {
  static const textFamily = 'Archivo';
  static const numberFamily = 'JetBrainsMono';

  static const tabular = [FontFeature.tabularFigures()];

  static const display = TextStyle(
    fontFamily: textFamily,
    fontSize: 28,
    height: 1.1,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    color: AppPalette.ink,
  );

  static const title = TextStyle(
    fontFamily: textFamily,
    fontSize: 17,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: AppPalette.ink,
  );

  static const body = TextStyle(
    fontFamily: textFamily,
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: AppPalette.inkSoft,
  );

  static const label = TextStyle(
    fontFamily: textFamily,
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.8,
    color: AppPalette.inkMute,
    fontFeatures: tabular,
  );

  static const button = TextStyle(
    fontFamily: textFamily,
    fontSize: 15,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.3,
  );

  static const number = TextStyle(
    fontFamily: numberFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppPalette.ink,
    fontFeatures: tabular,
  );
}

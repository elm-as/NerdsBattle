import 'package:flutter/painting.dart';

/// Palette NerdsBattle : esthétique ludique et gamifiée inspirée de Duolingo.
/// Boutons 3D avec biseau tactile, couleurs primaires vibrantes et surfaces
/// sombres contrastées pour maximiser la lisibilité des élèves.
abstract final class AppPalette {
  // --- Couleurs de marque Duolingo ---
  static const duoGreen = Color(0xFF58CC02);
  static const duoGreenShadow = Color(0xFF46A302);
  static const duoGreenLight = Color(0xFF79E618);

  static const duoBlue = Color(0xFF1CB0F6);
  static const duoBlueShadow = Color(0xFF1899D6);
  static const duoBlueLight = Color(0xFF64D2FF);

  static const duoOrange = Color(0xFFFF9600);
  static const duoOrangeShadow = Color(0xFFE08500);

  static const duoYellow = Color(0xFFFFC800);
  static const duoYellowShadow = Color(0xFFE5A500);

  static const duoRed = Color(0xFFFF4B4B);
  static const duoRedShadow = Color(0xFFEA2B2B);

  static const duoPurple = Color(0xFFCE82FF);
  static const duoPurpleShadow = Color(0xFFA855F7);

  // --- Surfaces & Contraste (Duolingo Midnight Dark) ---
  static const canvas = Color(0xFF131F24);
  static const panel = Color(0xFF18262C);
  static const panelRaised = Color(0xFF202F36);
  static const panelHighlight = Color(0xFF263842);
  static const border = Color(0xFF2B4550);
  static const borderShadow = Color(0xFF152228);

  // --- Typographie ---
  static const ink = Color(0xFFFFFFFF);
  static const inkSoft = Color(0xFFAFBFC6);
  static const inkMute = Color(0xFF778E99);

  // --- Rétrocompatibilité du système existant ---
  static const night = Color(0xFF131F24);
  static const panelShadow = Color(0xFF10191D);
  static const move = duoGreen;
  static const moveDeep = duoGreenShadow;
  static const moveLight = duoGreenLight;
  static const gold = duoYellow;
  static const goldDeep = duoYellowShadow;
  static const loss = duoRed;
  static const boardDark = Color(0xFF18262C);
  static const boardLight = Color(0xFF202F36);
}


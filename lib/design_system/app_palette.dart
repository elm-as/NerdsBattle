import 'package:flutter/painting.dart';

/// Palette académique claire NerdsBattle (« Academic Light Studio »).
///
/// Ancrée dans l'univers scolaire (papier crème `#F5F3EE`, cartes blanches
/// `#FFFFFF`, encre anthracite `#1E242B`, vert académique `#57852A` / `#10B981`).
/// Offre un contraste optimal pour la lecture prolongée de cours et d'équations.
abstract final class AppPalette {
  // --- Couleurs d'Arène Académique ---
  static const duoGreen = Color(0xFF0D9F6E); // Émeraude académique haute lisibilité sur fond clair
  static const duoGreenShadow = Color(0xFF047852);
  static const duoGreenLight = Color(0xFF059669); // Lisible aussi sur fond clair

  static const duoBlue = Color(0xFF2457D6); // Cobalt académique officiel
  static const duoBlueShadow = Color(0xFF1A3FA6);
  static const duoBlueLight = Color(0xFF3B6EF0);

  static const duoOrange = Color(0xFFEA580C); // Flamme de série lisible sur fond clair
  static const duoOrangeShadow = Color(0xFFC2410C);

  static const duoYellow = Color(0xFFD97706); // Or académique & trophées lisible sur blanc
  static const duoYellowShadow = Color(0xFFB45309);

  static const duoRed = Color(0xFFDC2626); // Erreur & alerte
  static const duoRedShadow = Color(0xFFB91C1C);

  static const duoPurple = Color(0xFF7C3AED); // Prestige & Philosophie
  static const duoPurpleShadow = Color(0xFF5B21B6);

  // --- Surfaces & Contraste (Thème Clair Épuré - Alabaster Studio) ---
  static const canvas = Color(0xFFF8F7F4); // Fond albâtre doux anti-éblouissement
  static const panel = Color(0xFFF1EFEA); // Surface secondaire pierre douce (champs, onglets)
  static const panelRaised = Color(0xFFFFFFFF); // Cartes blanches pures
  static const panelHighlight = Color(0xFFEAE6DF);
  static const border = Color(0xFFE6E3DC); // Bordure hairline discrète 1px
  static const borderBezel = Color(0xFFD6D2C9); // Lèvre discrète réservée aux boutons principaux
  static const borderShadow = Color(0x0A14191F); // Ombre douce et légère (4% opacité)

  /// Assombrit légèrement une couleur pour créer sa lèvre inférieure 3D opaque.
  static Color bezelOf(Color face, [double amount = 0.16]) {
    final hsl = HSLColor.fromColor(face);
    final lightness = (hsl.lightness - amount).clamp(0.08, 0.92);
    return hsl.withLightness(lightness).toColor();
  }

  // --- Surfaces d'état sémantiques claires (Options de quiz, bannières) ---
  static const successSurface = Color(0xFFECFDF5);
  static const errorSurface = Color(0xFFFEF2F2);
  static const warningSurface = Color(0xFFFFFBEB);
  static const infoSurface = Color(0xFFEFF6FF);

  // --- Typographie & Hiérarchie (Encre Anthracite sur Papier) ---
  static const ink = Color(0xFF14191F); // Encre principale haute densité
  static const inkSoft = Color(0xFF5A6572); // Texte secondaire calme
  static const inkMute = Color(0xFF8A94A0); // Labels & métadonnées discrets
  static const onAccent = Color(0xFFFFFFFF); // Texte blanc sur boutons colorés

  // --- Aliases sémantiques ---
  static const emerald = duoGreen;
  static const cobalt = duoBlue;
  static const amber = duoYellow;
  static const crimson = duoRed;

  // --- Rétrocompatibilité interne vers les surfaces claires ---
  static const night = panel;
  static const panelShadow = borderShadow;
  static const move = duoGreen;
  static const moveDeep = duoGreenShadow;
  static const moveLight = duoGreen;
  static const gold = duoYellow;
  static const goldDeep = duoYellowShadow;
  static const loss = duoRed;
  static const boardDark = panel;
  static const boardLight = panelRaised;
}

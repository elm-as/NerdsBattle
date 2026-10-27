import 'package:flutter/painting.dart';

/// Palette NerdsBattle : l'échiquier en salle d'étude.
/// Bruns chauds (bois, ardoise) plutôt que gris froids, vert « coup gagnant »,
/// or réservé aux récompenses. Reprise à l'identique du web pour la continuité.
abstract final class AppPalette {
  static const night = Color(0xFF1F1D1B);
  static const canvas = Color(0xFF262421);
  static const panel = Color(0xFF312E2B);
  static const panelRaised = Color(0xFF3C3935);
  static const border = Color(0xFF45413C);
  static const panelShadow = Color(0xFF1A1917);

  static const ink = Color(0xFFEDEAE4);
  static const inkSoft = Color(0xFFC4BFB6);
  static const inkMute = Color(0xFF9E9890);

  static const move = Color(0xFF7FB045);
  static const moveDeep = Color(0xFF57852A);
  static const moveLight = Color(0xFFA3D469);

  static const gold = Color(0xFFE3B341);
  static const goldDeep = Color(0xFFB38827);
  static const loss = Color(0xFFE0533D);

  static const boardDark = Color(0xFFB58863);
  static const boardLight = Color(0xFFF0D9B5);
}

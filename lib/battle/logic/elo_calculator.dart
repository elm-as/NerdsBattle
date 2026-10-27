import 'dart:math';
import 'battle_state.dart';

/// Moteur de calcul Elo adaptatif selon la formule standard Arpad Elo (FIDE / e-sport).
///
/// Ajuste dynamiquement la récompense et la sanction en fonction du différentiel de niveau
/// entre les deux élèves :
/// - Battre un adversaire mieux classé (underdog) rapporte un bonus d'Elo élevé (+20 à +35).
/// - Perdre contre un adversaire mieux classé n'entraîne qu'une perte modérée (-5 à -10).
/// - Perdre contre un adversaire moins bien classé est sévèrement sanctionné (-20 à -35).
/// - Gagner contre un adversaire beaucoup moins bien classé ne rapporte qu'un gain minime (+3 à +8).
class EloCalculator {
  const EloCalculator._();

  /// Facteur de volatilité K standard pour les matchs scolaires et rapides.
  static const int defaultKFactor = 32;

  /// Gain minimal garanti en cas de victoire (évite le +0 frustrant).
  static const int minWinDelta = 3;

  /// Perte minimale garantie en cas de défaite.
  static const int minLossDelta = 3;

  /// Variation absolue maximale pour un match unique.
  static const int maxDelta = 36;

  /// Calcule la variation d'Elo pour le joueur.
  ///
  /// Prend :
  /// - [playerElo] : Cote actuelle de l'élève (ex: 1200).
  /// - [opponentElo] : Cote de l'adversaire (ex: 1350).
  /// - [outcome] : Résultat du duel ([BattleOutcome.victory], [BattleOutcome.defeat], [BattleOutcome.draw]).
  ///
  /// Retourne le delta algébrique (ex: +26 ou -9).
  static int calculateDelta({
    required int playerElo,
    required int opponentElo,
    required BattleOutcome outcome,
  }) {
    // Calcul de l'espérance de score E = 1 / (1 + 10^((Rb - Ra) / 400))
    final eloDifference = (opponentElo - playerElo).clamp(-400, 400);
    final exponent = eloDifference / 400.0;
    final expectedScore = 1.0 / (1.0 + pow(10.0, exponent));

    final actualScore = switch (outcome) {
      BattleOutcome.victory => 1.0,
      BattleOutcome.draw => 0.5,
      BattleOutcome.defeat => 0.0,
    };

    final rawDelta = (defaultKFactor * (actualScore - expectedScore)).round();

    if (outcome == BattleOutcome.victory) {
      return rawDelta.clamp(minWinDelta, maxDelta);
    }
    if (outcome == BattleOutcome.defeat) {
      return rawDelta.clamp(-maxDelta, -minLossDelta);
    }
    return rawDelta.clamp(-maxDelta, maxDelta);
  }

  /// Fournit une appréciation pédagogique sur la performance selon l'écart d'Elo.
  static String describeMatchPerformance({
    required int playerElo,
    required int opponentElo,
    required BattleOutcome outcome,
  }) {
    final diff = opponentElo - playerElo;

    if (outcome == BattleOutcome.victory) {
      if (diff >= 100) return 'Exploit contre un adversaire supérieur !';
      if (diff <= -100) return 'Victoire logique confirmant ton rang.';
      return 'Belle victoire équilibrée.';
    }

    if (outcome == BattleOutcome.defeat) {
      if (diff >= 100) return 'Défaite honorable face à un élève plus expérimenté.';
      if (diff <= -100) return 'Attention : défaite surprise contre un adversaire à ta portée.';
      return 'Duel serré, la revanche t\'attend.';
    }

    return 'Match nul âprement disputé.';
  }
}

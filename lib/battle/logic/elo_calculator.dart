import 'dart:math';
import 'battle_state.dart';

/// Paliers de classement compétitif dans NerdsBattle.
enum EloTier {
  novice('Novice', 40, 3),
  initie('Initié', 32, 3),
  avance('Avancé', 24, 2),
  elite('Élite', 16, 1),
  grandMaitre('Grand Maître', 10, 1);

  const EloTier(this.label, this.kFactor, this.minWinDelta);

  final String label;
  final int kFactor;
  final int minWinDelta;
}

/// Moteur de calcul Elo adaptatif avec rareté progressive (diminution du facteur K).
///
/// Plus un élève progresse dans les hautes sphères du classement, plus les points
/// deviennent rares et difficiles à décrocher (« l'Elo gagne en valeur ») :
/// - Novice (< 1200) : K = 40, progression stimulante et gains généreux (+15 à +36).
/// - Initié (1200-1499) : K = 32, rythme standard de compétition (+10 à +25).
/// - Avancé (1500-1799) : K = 24, résistance accrue (+6 à +18).
/// - Élite (1800-2099) : K = 16, chaque point est cher (+3 à +12, minWin = +1).
/// - Grand Maître (>= 2100) : K = 10, sommet national où chaque point vaut de l'or (+1 à +8).
class EloCalculator {
  const EloCalculator._();

  /// Perte minimale garantie en cas de défaite.
  static const int minLossDelta = 2;

  /// Variation absolue maximale pour un match unique.
  static const int maxDelta = 36;

  /// Détermine le palier de classement compétitif selon l'Elo actuel.
  static EloTier resolveTier(int elo) {
    if (elo < 1200) return EloTier.novice;
    if (elo < 1500) return EloTier.initie;
    if (elo < 1800) return EloTier.avance;
    if (elo < 2100) return EloTier.elite;
    return EloTier.grandMaitre;
  }

  /// Retourne le facteur de volatilité K adapté au niveau du joueur.
  static int calculateKFactor(int playerElo) {
    return resolveTier(playerElo).kFactor;
  }

  /// Calcule la variation d'Elo selon les niveaux respectifs et la rareté du palier.
  ///
  /// Prend :
  /// - [playerElo] : Cote actuelle de l'élève (ex: 1850).
  /// - [opponentElo] : Cote de l'adversaire (ex: 1720).
  /// - [outcome] : Résultat du duel ([BattleOutcome.victory], [BattleOutcome.defeat], [BattleOutcome.draw]).
  ///
  /// Retourne le delta algébrique (ex: +3 ou -14).
  static int calculateDelta({
    required int playerElo,
    required int opponentElo,
    required BattleOutcome outcome,
  }) {
    final tier = resolveTier(playerElo);
    final kFactor = tier.kFactor;

    // Calcul de l'espérance de score E = 1 / (1 + 10^((Rb - Ra) / 400))
    final eloDifference = (opponentElo - playerElo).clamp(-400, 400);
    final exponent = eloDifference / 400.0;
    final expectedScore = 1.0 / (1.0 + pow(10.0, exponent));

    final actualScore = switch (outcome) {
      BattleOutcome.victory => 1.0,
      BattleOutcome.draw => 0.5,
      BattleOutcome.defeat => 0.0,
    };

    final rawDelta = (kFactor * (actualScore - expectedScore)).round();

    if (outcome == BattleOutcome.victory) {
      return rawDelta.clamp(tier.minWinDelta, maxDelta);
    }
    if (outcome == BattleOutcome.defeat) {
      return rawDelta.clamp(-maxDelta, -minLossDelta);
    }
    return rawDelta.clamp(-maxDelta, maxDelta);
  }

  /// Fournit une analyse pédagogique personnalisée selon le palier et l'écart.
  static String describeMatchPerformance({
    required int playerElo,
    required int opponentElo,
    required BattleOutcome outcome,
  }) {
    final tier = resolveTier(playerElo);
    final diff = opponentElo - playerElo;

    if (outcome == BattleOutcome.victory) {
      if (tier == EloTier.grandMaitre || tier == EloTier.elite) {
        return 'Victoire au sommet (${tier.label}) : chaque point arraché vaut de l\'or.';
      }
      if (diff >= 100) return 'Exploit face à un adversaire nettement supérieur !';
      if (diff <= -100) return 'Victoire logique confirmant ton rang.';
      return 'Belle victoire équilibrée.';
    }

    if (outcome == BattleOutcome.defeat) {
      if (diff <= -100) {
        return 'Attention : lourde sanction face à un adversaire moins bien classé.';
      }
      if (diff >= 100) {
        return 'Défaite honorable face à un joueur de calibre supérieur.';
      }
      return 'Duel serré, la revanche t\'attend.';
    }

    return 'Match nul âprement disputé.';
  }
}

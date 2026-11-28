import 'dart:math';
import 'battle_state.dart';

/// Instantané immuable de la progression d'un élève vers le palier Elo suivant.
class EloDivisionProgress {
  const EloDivisionProgress({
    required this.currentElo,
    required this.floorElo,
    required this.nextFloorElo,
    required this.currentRank,
    required this.nextRank,
    required this.progress,
    required this.pointsToNext,
  });

  final int currentElo;
  final int floorElo;
  final int nextFloorElo;
  final String currentRank;
  final String? nextRank;
  final double progress;
  final int pointsToNext;

  bool get isMaxRank => nextRank == null;
}

/// Ligues officielles de classement compétitif dans NerdsBattle.
enum EloTier {
  bronze('Bronze', 40, 3),
  silver('Argent', 32, 3),
  gold('Or', 24, 2),
  platinum('Platine', 16, 1),
  diamond('Diamant', 10, 1),
  legend('Légende', 10, 1);

  const EloTier(this.label, this.kFactor, this.minWinDelta);

  final String label;
  final int kFactor;
  final int minWinDelta;
}

/// Moteur de calcul Elo adaptatif avec rareté progressive (diminution du facteur K).
///
/// Plus un élève progresse dans les hautes sphères du classement, plus les points
/// deviennent rares et difficiles à décrocher (« l'Elo gagne en valeur ») :
/// - Bronze (< 1000) : K = 40, progression stimulante et gains généreux.
/// - Argent (1000-1499) : K = 32, rythme standard de compétition.
/// - Or (1500-1799) : K = 24, résistance accrue.
/// - Platine (1800-2099) : K = 16, chaque point est cher (minWin = +1).
/// - Diamant (2100-2399) : K = 12, élite académique.
/// - Légende (>= 2400) : K = 10, sommet national où chaque point vaut de l'or.
class EloCalculator {
  const EloCalculator._();

  /// Elo de départ officiel d'un nouvel élève inscrit.
  static const int initialElo = 400;

  /// Plancher Elo absolu.
  static const int minElo = 200;

  /// Perte minimale garantie en cas de défaite.
  static const int minLossDelta = 2;

  /// Variation absolue maximale pour un match unique.
  static const int maxDelta = 36;

  /// Détermine la ligue compétitive selon l'Elo actuel.
  static EloTier resolveTier(int elo) {
    if (elo < 1200) return EloTier.bronze;
    if (elo < 1500) return EloTier.silver;
    if (elo < 1800) return EloTier.gold;
    if (elo < 2100) return EloTier.platinum;
    if (elo < 2400) return EloTier.diamond;
    return EloTier.legend;
  }

  /// Détermine la sous-division romaine ('III', 'II', 'I') au sein de la ligue.
  static String resolveDivision(int elo) {
    if (elo >= 2400) return '';
    final sub = elo.clamp(0, 2399) % 300;
    if (sub < 100) return 'III';
    if (sub < 200) return 'II';
    return 'I';
  }

  /// Retourne l'intitulé complet du rang (ex: "Or II" ou "Légende").
  static String formatFullRank(int elo) {
    final tier = resolveTier(elo);
    final division = resolveDivision(elo);
    if (division.isEmpty) return tier.label;
    return '${tier.label} $division';
  }

  /// Calcule la progression exacte vers la division ou ligue suivante.
  ///
  /// Prend [elo] (entier >= 0). Retourne un [EloDivisionProgress] borné dans [0, 1]
  /// avec le nombre de points restants avant promotion (`0` au rang Légende).
  static EloDivisionProgress computeDivisionProgress(int elo) {
    final safeElo = elo < minElo ? minElo : elo;
    final currentRank = formatFullRank(safeElo);

    if (safeElo >= 2400) {
      return EloDivisionProgress(
        currentElo: safeElo,
        floorElo: 2400,
        nextFloorElo: 2400,
        currentRank: currentRank,
        nextRank: null,
        progress: 1.0,
        pointsToNext: 0,
      );
    }

    // Les divisions sont espacées de 100 points (200->300, ..., 2300->2400).
    final floorElo = (safeElo ~/ 100) * 100;
    final nextFloorElo = floorElo + 100;
    final ratio = ((safeElo - floorElo) / 100.0).clamp(0.0, 1.0);

    return EloDivisionProgress(
      currentElo: safeElo,
      floorElo: floorElo,
      nextFloorElo: nextFloorElo,
      currentRank: currentRank,
      nextRank: formatFullRank(nextFloorElo),
      progress: ratio,
      pointsToNext: nextFloorElo - safeElo,
    );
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
      if (tier == EloTier.legend || tier == EloTier.diamond || tier == EloTier.platinum) {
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

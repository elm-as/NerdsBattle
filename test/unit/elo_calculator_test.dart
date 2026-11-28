import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/battle/logic/battle_state.dart';
import 'package:nerdsbattle_app/battle/logic/elo_calculator.dart';

void main() {
  group('EloCalculator', () {
    test('resolveTier classe correctement les élèves par ligue', () {
      expect(EloCalculator.resolveTier(950), EloTier.bronze);
      expect(EloCalculator.resolveTier(1199), EloTier.bronze);
      expect(EloCalculator.resolveTier(1200), EloTier.silver);
      expect(EloCalculator.resolveTier(1499), EloTier.silver);
      expect(EloCalculator.resolveTier(1500), EloTier.gold);
      expect(EloCalculator.resolveTier(1799), EloTier.gold);
      expect(EloCalculator.resolveTier(1800), EloTier.platinum);
      expect(EloCalculator.resolveTier(2099), EloTier.platinum);
      expect(EloCalculator.resolveTier(2100), EloTier.diamond);
      expect(EloCalculator.resolveTier(2399), EloTier.diamond);
      expect(EloCalculator.resolveTier(2400), EloTier.legend);
    });

    test('resolveDivision et formatFullRank retournent la sous-division romaine exacte', () {
      expect(EloCalculator.resolveDivision(1220), 'III');
      expect(EloCalculator.resolveDivision(1350), 'II');
      expect(EloCalculator.resolveDivision(1450), 'I');
      expect(EloCalculator.resolveDivision(2450), '');
      expect(EloCalculator.formatFullRank(1620), 'Or II');
      expect(EloCalculator.formatFullRank(2500), 'Légende');
    });

    test('la valeur d\'une victoire diminue drastiquement à mesure qu\'on monte de rang', () {
      final bronzeWin = EloCalculator.calculateDelta(
        playerElo: 1000,
        opponentElo: 1000,
        outcome: BattleOutcome.victory,
      );
      final silverWin = EloCalculator.calculateDelta(
        playerElo: 1300,
        opponentElo: 1300,
        outcome: BattleOutcome.victory,
      );
      final goldWin = EloCalculator.calculateDelta(
        playerElo: 1600,
        opponentElo: 1600,
        outcome: BattleOutcome.victory,
      );
      final platinumWin = EloCalculator.calculateDelta(
        playerElo: 1900,
        opponentElo: 1900,
        outcome: BattleOutcome.victory,
      );
      final diamondWin = EloCalculator.calculateDelta(
        playerElo: 2200,
        opponentElo: 2200,
        outcome: BattleOutcome.victory,
      );

      // Vérification de la rareté progressive : 20 > 16 > 12 > 8 > 5
      expect(bronzeWin, 20);
      expect(silverWin, 16);
      expect(goldWin, 12);
      expect(platinumWin, 8);
      expect(diamondWin, 5);
    });

    test('à haut rang (Diamant/Légende), une victoire facile ne rapporte que +1 Elo', () {
      final highTierWinAgainstUnderdog = EloCalculator.calculateDelta(
        playerElo: 2200,
        opponentElo: 1800,
        outcome: BattleOutcome.victory,
      );

      expect(highTierWinAgainstUnderdog, 1);
    });

    test('à haut rang, la défaite contre plus faible est très asymétrique', () {
      final gmWin = EloCalculator.calculateDelta(
        playerElo: 2200,
        opponentElo: 1800,
        outcome: BattleOutcome.victory,
      );
      final gmLoss = EloCalculator.calculateDelta(
        playerElo: 2200,
        opponentElo: 1800,
        outcome: BattleOutcome.defeat,
      );

      expect(gmWin, 1);
      expect(gmLoss, lessThanOrEqualTo(-9));
      expect(gmLoss.abs(), greaterThan(gmWin * 8));
    });

    test('underdog qui gagne contre un fort reçoit une récompense maximale', () {
      final winDelta = EloCalculator.calculateDelta(
        playerElo: 1100,
        opponentElo: 1400,
        outcome: BattleOutcome.victory,
      );

      expect(winDelta, greaterThanOrEqualTo(25));
      expect(winDelta, lessThanOrEqualTo(EloCalculator.maxDelta));
    });

    test('describeMatchPerformance adapte le message selon le palier au sommet', () {
      final gmMessage = EloCalculator.describeMatchPerformance(
        playerElo: 2150,
        opponentElo: 2100,
        outcome: BattleOutcome.victory,
      );
      expect(gmMessage, contains('vaut de l\'or'));
    });

    test('computeDivisionProgress calcule la progression et l\'écart avant promotion', () {
      final gold2 = EloCalculator.computeDivisionProgress(1620);
      expect(gold2.currentRank, 'Or II');
      expect(gold2.nextRank, 'Or I');
      expect(gold2.floorElo, 1600);
      expect(gold2.nextFloorElo, 1700);
      expect(gold2.pointsToNext, 80);
      expect(gold2.progress, closeTo(0.20, 0.001));
      expect(gold2.isMaxRank, isFalse);

      final legend = EloCalculator.computeDivisionProgress(2450);
      expect(legend.currentRank, 'Légende');
      expect(legend.nextRank, isNull);
      expect(legend.pointsToNext, 0);
      expect(legend.progress, 1.0);
      expect(legend.isMaxRank, isTrue);
    });
  });
}

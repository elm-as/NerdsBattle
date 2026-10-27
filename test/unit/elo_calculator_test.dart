import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/battle/logic/battle_state.dart';
import 'package:nerdsbattle_app/battle/logic/elo_calculator.dart';

void main() {
  group('EloCalculator', () {
    test('resolveTier classe correctement les élèves par palier', () {
      expect(EloCalculator.resolveTier(950), EloTier.novice);
      expect(EloCalculator.resolveTier(1199), EloTier.novice);
      expect(EloCalculator.resolveTier(1200), EloTier.initie);
      expect(EloCalculator.resolveTier(1499), EloTier.initie);
      expect(EloCalculator.resolveTier(1500), EloTier.avance);
      expect(EloCalculator.resolveTier(1799), EloTier.avance);
      expect(EloCalculator.resolveTier(1800), EloTier.elite);
      expect(EloCalculator.resolveTier(2099), EloTier.elite);
      expect(EloCalculator.resolveTier(2100), EloTier.grandMaitre);
      expect(EloCalculator.resolveTier(2400), EloTier.grandMaitre);
    });

    test('la valeur d\'une victoire diminue drastiquement à mesure qu\'on monte de rang', () {
      // Victoire à niveau égal pour chaque palier
      final noviceWin = EloCalculator.calculateDelta(
        playerElo: 1000,
        opponentElo: 1000,
        outcome: BattleOutcome.victory,
      );
      final initieWin = EloCalculator.calculateDelta(
        playerElo: 1300,
        opponentElo: 1300,
        outcome: BattleOutcome.victory,
      );
      final avanceWin = EloCalculator.calculateDelta(
        playerElo: 1600,
        opponentElo: 1600,
        outcome: BattleOutcome.victory,
      );
      final eliteWin = EloCalculator.calculateDelta(
        playerElo: 1900,
        opponentElo: 1900,
        outcome: BattleOutcome.victory,
      );
      final grandMaitreWin = EloCalculator.calculateDelta(
        playerElo: 2200,
        opponentElo: 2200,
        outcome: BattleOutcome.victory,
      );

      // Vérification de la rareté progressive : 20 > 16 > 12 > 8 > 5
      expect(noviceWin, 20);
      expect(initieWin, 16);
      expect(avanceWin, 12);
      expect(eliteWin, 8);
      expect(grandMaitreWin, 5);
    });

    test('à haut rang (Grand Maître), une victoire facile ne rapporte que +1 Elo', () {
      final gmWinAgainstUnderdog = EloCalculator.calculateDelta(
        playerElo: 2200,
        opponentElo: 1800,
        outcome: BattleOutcome.victory,
      );

      // Le +1 est extrêmement difficile à obtenir et vaut de l'or
      expect(gmWinAgainstUnderdog, 1);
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
      // Il faut au moins 9 victoires parfaites pour rattraper une seule défaite !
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
  });
}

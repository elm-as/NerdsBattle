import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/battle/logic/battle_state.dart';
import 'package:nerdsbattle_app/battle/logic/elo_calculator.dart';

void main() {
  group('EloCalculator', () {
    test('match équilibré (1200 vs 1200) attribue ±16', () {
      final winDelta = EloCalculator.calculateDelta(
        playerElo: 1200,
        opponentElo: 1200,
        outcome: BattleOutcome.victory,
      );
      final lossDelta = EloCalculator.calculateDelta(
        playerElo: 1200,
        opponentElo: 1200,
        outcome: BattleOutcome.defeat,
      );

      expect(winDelta, 16);
      expect(lossDelta, -16);
    });

    test('underdog qui gagne contre un fort (+300) reçoit une récompense maximale', () {
      final winDelta = EloCalculator.calculateDelta(
        playerElo: 1100,
        opponentElo: 1400,
        outcome: BattleOutcome.victory,
      );

      // Le gain doit être fortement valorisé (> 25)
      expect(winDelta, greaterThanOrEqualTo(25));
      expect(winDelta, lessThanOrEqualTo(EloCalculator.maxDelta));
    });

    test('underdog qui perd contre un fort (-300) subit une punition minimale', () {
      final lossDelta = EloCalculator.calculateDelta(
        playerElo: 1100,
        opponentElo: 1400,
        outcome: BattleOutcome.defeat,
      );

      // La perte doit être très indulgente (entre -3 et -9)
      expect(lossDelta, greaterThanOrEqualTo(-9));
      expect(lossDelta, lessThanOrEqualTo(-EloCalculator.minLossDelta));
    });

    test('favori (+300) qui perd contre un débutant subit la sanction maximale', () {
      final lossDelta = EloCalculator.calculateDelta(
        playerElo: 1400,
        opponentElo: 1100,
        outcome: BattleOutcome.defeat,
      );

      // La sanction pour le favori battu par surprise doit être sévère (<= -25)
      expect(lossDelta, lessThanOrEqualTo(-25));
      expect(lossDelta, greaterThanOrEqualTo(-EloCalculator.maxDelta));
    });

    test('favori (+300) qui gagne contre un débutant ne reçoit qu\'un gain modéré', () {
      final winDelta = EloCalculator.calculateDelta(
        playerElo: 1400,
        opponentElo: 1100,
        outcome: BattleOutcome.victory,
      );

      // Victoire attendue : gain faible mais garanti (entre +3 et +8)
      expect(winDelta, greaterThanOrEqualTo(EloCalculator.minWinDelta));
      expect(winDelta, lessThanOrEqualTo(8));
    });

    test('describeMatchPerformance fournit des messages adaptés au différentiel', () {
      final exploitMessage = EloCalculator.describeMatchPerformance(
        playerElo: 1000,
        opponentElo: 1250,
        outcome: BattleOutcome.victory,
      );
      expect(exploitMessage, contains('Exploit'));

      final surpriseLossMessage = EloCalculator.describeMatchPerformance(
        playerElo: 1300,
        opponentElo: 1050,
        outcome: BattleOutcome.defeat,
      );
      expect(surpriseLossMessage, contains('défaite surprise'));
    });
  });
}

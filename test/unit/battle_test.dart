import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/battle/logic/battle_state.dart';
import 'package:nerdsbattle_app/quiz/data/quiz_question.dart';

void main() {
  group('QuizQuestion', () {
    test('isCorrect identifie la bonne réponse', () {
      const question = QuizQuestion(
        id: 'q1',
        prompt: 'Combien font 2 + 2 ?',
        options: ['3', '4', '5'],
        correctIndex: 1,
        explanation: 'Addition basique',
        subject: 'maths',
      );

      expect(question.isCorrect(1), isTrue);
      expect(question.isCorrect(0), isFalse);
    });
  });

  group('BattleState', () {
    test('calcule correctement la victoire et le gain d\'Elo', () {
      const state = BattleState(
        status: BattleStatus.finished,
        questions: [],
        currentIndex: 0,
        playerScore: 4,
        opponentScore: 2,
        opponentName: 'Bot',
        opponentElo: 1000,
      );

      expect(state.outcome, BattleOutcome.victory);
      expect(state.eloDelta, 25);
      expect(state.xpGained, 4 * 20 + 50);
    });

    test('calcule correctement la défaite et la perte d\'Elo', () {
      const state = BattleState(
        status: BattleStatus.finished,
        questions: [],
        currentIndex: 0,
        playerScore: 1,
        opponentScore: 3,
        opponentName: 'Bot',
        opponentElo: 1000,
      );

      expect(state.outcome, BattleOutcome.defeat);
      expect(state.eloDelta, -15);
      expect(state.xpGained, 1 * 20 + 10);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/battle/logic/battle_state.dart';
import 'package:nerdsbattle_app/quiz/data/questions_repository.dart';
import 'package:nerdsbattle_app/quiz/data/quiz_question.dart';
import 'package:nerdsbattle_app/subjects/data/syllabus_repository.dart';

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
        playerElo: 1000,
      );

      expect(state.outcome, BattleOutcome.victory);
      expect(state.eloDelta, 20);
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
        playerElo: 1000,
      );

      expect(state.outcome, BattleOutcome.defeat);
      expect(state.eloDelta, -20);
      expect(state.xpGained, 1 * 20 + 10);
    });

    test('mode solo ne modifie jamais l\'Elo mais octroie l\'XP', () {
      const state = BattleState(
        status: BattleStatus.finished,
        mode: BattleMode.solo,
        questions: [],
        currentIndex: 0,
        playerScore: 5,
        opponentScore: 0,
        opponentName: 'Entraînement',
        opponentElo: 1000,
      );

      expect(state.outcome, BattleOutcome.victory);
      expect(state.eloDelta, 0);
      expect(state.xpGained, 5 * 20 + 50);
    });

    test('mode ami conserve le code de salon', () {
      const state = BattleState(
        status: BattleStatus.matching,
        mode: BattleMode.friend,
        roomCode: 'NB-7788',
        questions: [],
        currentIndex: 0,
        playerScore: 0,
        opponentScore: 0,
        opponentName: 'En attente...',
        opponentElo: 1000,
      );

      expect(state.mode, BattleMode.friend);
      expect(state.roomCode, 'NB-7788');
    });
  });

  group('QuestionsRepository & SyllabusRepository', () {
    test('parseCourseQuestions gère QCM, Vrai/Faux et ignore les entrées invalides', () {
      final parsed = QuestionsRepository.parseCourseQuestions(
        [
          {
            'id': 'q1',
            'type': 'mcq',
            'prompt': 'Dérivée de x² ?',
            'options': ['x', '2x', 'x²'],
            'answer': 1,
            'explanation': 'Puissance n*x^(n-1).',
          },
          {
            'id': 'q2',
            'type': 'truefalse',
            'prompt': 'e⁰ = 1',
            'answer': true,
            'explanation': 'Tout nombre non nul puissance 0 vaut 1.',
          },
          {
            'type': 'truefalse',
            'prompt': 'cos(π) = 1',
            'answer': 'false',
          },
          {'type': 'mcq', 'prompt': '', 'options': ['A', 'B']},
          {'type': 'mcq', 'prompt': 'Incomplète', 'options': ['Seule']},
        ],
        'maths',
      );

      expect(parsed.length, 3);
      expect(parsed[0].correctIndex, 1);
      expect(parsed[0].options, ['x', '2x', 'x²']);
      expect(parsed[1].options, ['Vrai', 'Faux']);
      expect(parsed[1].correctIndex, 0);
      expect(parsed[2].options, ['Vrai', 'Faux']);
      expect(parsed[2].correctIndex, 1);
    });

    test('resolveBaseLevel normalise terminale-c vers terminale', () {
      expect(SyllabusRepository.resolveBaseLevel('terminale-c'), 'terminale');
      expect(SyllabusRepository.resolveBaseLevel('premiere-d'), 'premiere');
      expect(SyllabusRepository.resolveBaseLevel('3eme'), '3eme');
    });
  });
}

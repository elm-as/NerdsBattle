import 'dart:math';

import '../../quiz/data/quiz_question.dart';
import 'battle_state.dart';
import 'elo_calculator.dart';

const List<String> _fallbackBotNames = [
  'Awa Touré',
  'Yao Kouamé',
  'Sarah Diallo',
  'Marc N\'Guessan',
  'Fatou Bamba',
];

/// État initial d'attente de matchmaking avant lancement d'un duel.
BattleState initialBattleState() => const BattleState(
      status: BattleStatus.matching,
      questions: [],
      currentIndex: 0,
      playerScore: 0,
      opponentScore: 0,
      opponentName: 'Recherche...',
      opponentElo: EloCalculator.initialElo,
      playerElo: EloCalculator.initialElo,
    );

/// Retourne le libellé affiché pendant la recherche ou préparation du duel.
String resolveMatchingTitle({
  required BattleMode mode,
  String? roomCode,
  String? courseSlug,
}) {
  if (mode == BattleMode.solo) {
    return courseSlug != null
        ? 'Préparation du quiz chapitre...'
        : 'Préparation du quiz...';
  }
  if (mode == BattleMode.friend) {
    return 'Salon privé ($roomCode) • En attente...';
  }
  return 'Recherche d\'un adversaire...';
}

/// Génère un adversaire bot équilibré autour de l'Elo du joueur si aucun rival ne répond.
({String name, int elo}) pickFallbackBotProfile({
  required int playerElo,
  required Random random,
}) {
  final opponentName =
      _fallbackBotNames[random.nextInt(_fallbackBotNames.length)];
  final eloGap = random.nextInt(181) - 90;
  final opponentElo = max(EloCalculator.minElo, playerElo + eloGap);
  return (name: opponentName, elo: opponentElo);
}

/// Choisit la réponse simulée du bot avec un taux de réussite cible de 65%.
int pickSimulatedBotAnswer({
  required QuizQuestion question,
  required Random random,
}) {
  final answersCorrectly = random.nextDouble() < 0.65;
  return answersCorrectly ? question.correctIndex : random.nextInt(4);
}

/// Calcule le score cumulé de l'adversaire à partir de ses réponses indexées par question.
int computeOpponentScore({
  required List<QuizQuestion> questions,
  required Map<int, int> answersByIndex,
}) {
  var score = 0;
  for (final entry in answersByIndex.entries) {
    final idx = entry.key;
    final isValidIndex = idx >= 0 && idx < questions.length;
    if (isValidIndex && questions[idx].isCorrect(entry.value)) {
      score += 1;
    }
  }
  return score;
}

/// Enregistre de manière pure la réponse du joueur, met à jour le combo et ajoute l'erreur éventuelle.
BattleState applyPlayerAnswer({
  required BattleState state,
  required int optionIndex,
}) {
  final question = state.currentQuestion;
  if (question == null) return state;

  final isCorrect = question.isCorrect(optionIndex);
  final nextStreak = isCorrect ? state.currentStreak + 1 : 0;
  final nextBestStreak = max(state.bestStreak, nextStreak);
  final updatedMistakes = isCorrect
      ? state.mistakes
      : [
          ...state.mistakes,
          BattleMistake(question: question, selectedOptionIndex: optionIndex),
        ];

  return state.copyWith(
    selectedAnswer: optionIndex,
    playerScore: isCorrect ? state.playerScore + 1 : state.playerScore,
    currentStreak: nextStreak,
    bestStreak: nextBestStreak,
    mistakes: updatedMistakes,
  );
}

/// Enregistre la réponse adverse pour [questionIndex] en gérant le désordre réseau.
BattleState applyOpponentAnswer({
  required BattleState state,
  required int questionIndex,
  required int answerIndex,
}) {
  if (questionIndex < 0 || questionIndex >= state.questions.length) {
    return state;
  }
  if (state.opponentAnswers.containsKey(questionIndex)) {
    return state;
  }

  final updatedMap = Map<int, int>.from(state.opponentAnswers)
    ..[questionIndex] = answerIndex;
  final updatedScore = computeOpponentScore(
    questions: state.questions,
    answersByIndex: updatedMap,
  );

  return state.copyWith(
    opponentAnswers: updatedMap,
    opponentAnswer:
        questionIndex == state.currentIndex ? answerIndex : state.opponentAnswer,
    opponentScore: updatedScore,
  );
}

/// Marque la question courante comme expirée (-1) lorsqu'aucune réponse n'a été donnée.
BattleState applyQuestionTimeout(BattleState state) {
  final question = state.currentQuestion;
  if (state.isCurrentAnswered || question == null) {
    return state;
  }
  return state.copyWith(
    selectedAnswer: -1,
    currentStreak: 0,
    mistakes: [
      ...state.mistakes,
      BattleMistake(question: question, selectedOptionIndex: -1),
    ],
  );
}

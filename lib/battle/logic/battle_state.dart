import '../../quiz/data/quiz_question.dart';

enum BattleStatus { matching, active, finished }
enum BattleOutcome { victory, defeat, draw }
enum BattleMode { ranked, solo, friend }

/// État immuable d'un duel en cours.
class BattleState {
  const BattleState({
    required this.status,
    required this.questions,
    required this.currentIndex,
    required this.playerScore,
    required this.opponentScore,
    required this.opponentName,
    required this.opponentElo,
    this.mode = BattleMode.ranked,
    this.roomCode,
    this.isRealtime = false,
    this.selectedAnswer,
    this.opponentAnswer,
    this.secondsLeft = 15,
  });

  final BattleStatus status;
  final BattleMode mode;
  final String? roomCode;
  final bool isRealtime;
  final List<QuizQuestion> questions;
  final int currentIndex;
  final int playerScore;
  final int opponentScore;
  final String opponentName;
  final int opponentElo;
  final int? selectedAnswer;
  final int? opponentAnswer;
  final int secondsLeft;

  QuizQuestion? get currentQuestion {
    if (currentIndex >= 0 && currentIndex < questions.length) {
      return questions[currentIndex];
    }
    return null;
  }

  bool get isCurrentAnswered => selectedAnswer != null;

  BattleOutcome get outcome {
    if (playerScore > opponentScore) return BattleOutcome.victory;
    if (playerScore < opponentScore) return BattleOutcome.defeat;
    return BattleOutcome.draw;
  }

  int get eloDelta {
    if (mode == BattleMode.solo) return 0;
    switch (outcome) {
      case BattleOutcome.victory:
        return 25;
      case BattleOutcome.defeat:
        return -15;
      case BattleOutcome.draw:
        return 5;
    }
  }

  int get xpGained => playerScore * 20 + (outcome == BattleOutcome.victory ? 50 : 10);

  BattleState copyWith({
    BattleStatus? status,
    BattleMode? mode,
    String? roomCode,
    bool? isRealtime,
    List<QuizQuestion>? questions,
    int? currentIndex,
    int? playerScore,
    int? opponentScore,
    String? opponentName,
    int? opponentElo,
    int? selectedAnswer,
    int? opponentAnswer,
    int? secondsLeft,
    bool clearAnswers = false,
  }) {
    return BattleState(
      status: status ?? this.status,
      mode: mode ?? this.mode,
      roomCode: roomCode ?? this.roomCode,
      isRealtime: isRealtime ?? this.isRealtime,
      questions: questions ?? this.questions,
      currentIndex: currentIndex ?? this.currentIndex,
      playerScore: playerScore ?? this.playerScore,
      opponentScore: opponentScore ?? this.opponentScore,
      opponentName: opponentName ?? this.opponentName,
      opponentElo: opponentElo ?? this.opponentElo,
      selectedAnswer: clearAnswers ? null : (selectedAnswer ?? this.selectedAnswer),
      opponentAnswer: clearAnswers ? null : (opponentAnswer ?? this.opponentAnswer),
      secondsLeft: secondsLeft ?? this.secondsLeft,
    );
  }
}

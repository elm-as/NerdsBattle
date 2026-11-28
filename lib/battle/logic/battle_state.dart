import '../../quiz/data/quiz_question.dart';
import 'elo_calculator.dart';

enum BattleStatus { matching, active, finished }
enum BattleOutcome { victory, defeat, draw }
enum BattleMode { ranked, solo, friend }

/// Représente une erreur commise pendant un duel ou un quiz d'entraînement.
class BattleMistake {
  const BattleMistake({
    required this.question,
    required this.selectedOptionIndex,
  });

  final QuizQuestion question;
  final int selectedOptionIndex;

  bool get wasTimeout => selectedOptionIndex < 0;
}

/// État immuable d'un duel ou quiz d'entraînement en cours.
class BattleState {
  const BattleState({
    required this.status,
    required this.questions,
    required this.currentIndex,
    required this.playerScore,
    required this.opponentScore,
    required this.opponentName,
    required this.opponentElo,
    this.playerElo = 1000,
    this.mode = BattleMode.ranked,
    this.roomCode,
    this.roomId,
    this.isRealtime = false,
    this.selectedAnswer,
    this.opponentAnswer,
    this.opponentAnswers = const {},
    this.mistakes = const [],
    this.waitingForOpponentSync = false,
    this.shouldShowInterstitialAd = false,
    this.secondsLeft = 15,
    this.currentStreak = 0,
    this.bestStreak = 0,
  });

  final BattleStatus status;
  final BattleMode mode;
  final String? roomCode;
  final String? roomId;
  final bool isRealtime;
  final List<QuizQuestion> questions;
  final int currentIndex;
  final int playerScore;
  final int opponentScore;
  final String opponentName;
  final int opponentElo;
  final int playerElo;
  final int? selectedAnswer;
  final int? opponentAnswer;
  final Map<int, int> opponentAnswers;
  final List<BattleMistake> mistakes;
  final bool waitingForOpponentSync;
  final bool shouldShowInterstitialAd;
  final int secondsLeft;
  final int currentStreak;
  final int bestStreak;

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
    return EloCalculator.calculateDelta(
      playerElo: playerElo,
      opponentElo: opponentElo,
      outcome: outcome,
    );
  }

  EloTier get playerTier => EloCalculator.resolveTier(playerElo);
  EloTier get opponentTier => EloCalculator.resolveTier(opponentElo);

  String get matchInsight => EloCalculator.describeMatchPerformance(
        playerElo: playerElo,
        opponentElo: opponentElo,
        outcome: outcome,
      );

  int get xpGained => playerScore * 20 + (outcome == BattleOutcome.victory ? 50 : 10);

  BattleState copyWith({
    BattleStatus? status,
    BattleMode? mode,
    String? roomCode,
    String? roomId,
    bool? isRealtime,
    List<QuizQuestion>? questions,
    int? currentIndex,
    int? playerScore,
    int? opponentScore,
    String? opponentName,
    int? opponentElo,
    int? playerElo,
    int? selectedAnswer,
    int? opponentAnswer,
    Map<int, int>? opponentAnswers,
    List<BattleMistake>? mistakes,
    bool? waitingForOpponentSync,
    bool? shouldShowInterstitialAd,
    int? secondsLeft,
    int? currentStreak,
    int? bestStreak,
    bool clearAnswers = false,
  }) {
    final resolvedOpponentAnswers = opponentAnswers ?? this.opponentAnswers;
    final nextIndex = currentIndex ?? this.currentIndex;
    final resolvedOpponentAnswer = clearAnswers
        ? resolvedOpponentAnswers[nextIndex]
        : (opponentAnswer ?? this.opponentAnswer);

    return BattleState(
      status: status ?? this.status,
      mode: mode ?? this.mode,
      roomCode: roomCode ?? this.roomCode,
      roomId: roomId ?? this.roomId,
      isRealtime: isRealtime ?? this.isRealtime,
      questions: questions ?? this.questions,
      currentIndex: nextIndex,
      playerScore: playerScore ?? this.playerScore,
      opponentScore: opponentScore ?? this.opponentScore,
      opponentName: opponentName ?? this.opponentName,
      opponentElo: opponentElo ?? this.opponentElo,
      playerElo: playerElo ?? this.playerElo,
      selectedAnswer: clearAnswers ? null : (selectedAnswer ?? this.selectedAnswer),
      opponentAnswer: resolvedOpponentAnswer,
      opponentAnswers: resolvedOpponentAnswers,
      mistakes: mistakes ?? this.mistakes,
      waitingForOpponentSync:
          waitingForOpponentSync ?? this.waitingForOpponentSync,
      shouldShowInterstitialAd:
          shouldShowInterstitialAd ?? this.shouldShowInterstitialAd,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
    );
  }
}

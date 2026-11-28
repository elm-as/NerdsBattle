import 'dart:math';

import '../../quiz/data/questions_repository.dart';
import '../../quiz/data/quiz_question.dart';
import '../data/battle_history_repository.dart';
import '../data/matchmaking_repository.dart';
import 'battle_state.dart';
import 'elo_calculator.dart';

/// Résout les questions du duel depuis la salle serveur ou le repli local.
Future<List<QuizQuestion>> resolveBattleQuestions({
  required QuestionsRepository questionsRepo,
  RankedRoomSession? rankedRoom,
  required ({String? subject, String? levelId, String? courseSlug}) criteria,
}) async {
  final roomQuestions = rankedRoom?.questions ?? const <QuizQuestion>[];
  if (roomQuestions.isNotEmpty) return roomQuestions;
  return questionsRepo.fetchBattleQuestions(
    subject: criteria.subject,
    levelId: criteria.levelId,
    courseSlug: criteria.courseSlug,
    count: 5,
  );
}

/// Persiste le résultat final côté serveur (RPC room) ou en mode solo/hors-salle.
Future<void> persistFinishedOutcome({
  required BattleState state,
  required MatchmakingRepository matchmakingRepo,
  required BattleHistoryRepository historyRepo,
}) async {
  final userId = matchmakingRepo.currentUserId;
  if (userId == null) return;

  final roomId = state.roomId;
  final serverFinished =
      roomId != null ? await matchmakingRepo.finishBattleMatch(roomId) : false;
  if (serverFinished) return;

  final record = buildBattleOutcomeRecord(userId: userId, finishedState: state);
  if (state.mode == BattleMode.solo) {
    await historyRepo.recordSoloOutcome(record);
    return;
  }
  await historyRepo.recordBattleOutcome(record);
}

/// Construit le bilan pré-calculé à persister pour un match ou quiz terminé.
BattleOutcomeRecord buildBattleOutcomeRecord({
  required String userId,
  required BattleState finishedState,
}) {
  final isPvp = finishedState.mode != BattleMode.solo;
  final isRanked = finishedState.mode == BattleMode.ranked;
  final isVictory = isPvp && finishedState.outcome == BattleOutcome.victory;
  final newElo = isRanked
      ? max(EloCalculator.minElo, finishedState.playerElo + finishedState.eloDelta)
      : finishedState.playerElo;
  final tier = EloCalculator.resolveTier(newElo);
  final subject = finishedState.questions.isNotEmpty
      ? finishedState.questions.first.subject
      : 'maths';
  final courseId = finishedState.questions.isNotEmpty
      ? finishedState.questions.first.id
      : 'arena_duel';

  return BattleOutcomeRecord(
    userId: userId,
    courseId: courseId,
    subjectId: subject,
    mode: finishedState.mode == BattleMode.solo ? 'solo' : '1v1',
    isPvp: isPvp,
    isRanked: isRanked,
    isVictory: isVictory,
    isDefeat: isPvp && finishedState.outcome == BattleOutcome.defeat,
    playerScore: finishedState.playerScore,
    totalQuestions: finishedState.questions.length,
    eloDelta: finishedState.eloDelta,
    newElo: newElo,
    eloRank: tier.name.toLowerCase(),
    eloDivision: EloCalculator.resolveDivision(newElo),
    earnedXp: finishedState.xpGained > 0
        ? finishedState.xpGained
        : (isVictory ? 50 : 20),
  );
}

import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../leaderboard/logic/leaderboard_providers.dart';
import '../../monetization/logic/monetization_providers.dart';
import '../../profile/logic/profile_providers.dart';
import '../../quiz/data/questions_repository.dart';
import '../../retention/logic/retention_providers.dart';
import '../data/battle_history_repository.dart';
import '../data/matchmaking_repository.dart';
import '../data/realtime_battle_service.dart';
import 'battle_dependencies.dart';
import 'battle_record_builder.dart';
import 'battle_scoring.dart';
import 'battle_state.dart';
import 'elo_calculator.dart';

export 'battle_dependencies.dart';

final battleNotifierProvider =
    NotifierProvider<BattleNotifier, BattleState>(BattleNotifier.new);

class BattleNotifier extends Notifier<BattleState> {
  Timer? _questionTimer;
  Timer? _opponentTimer;
  Timer? _matchmakingTimeout;
  Timer? _syncTimeout;
  StreamSubscription<RealtimeBattleEvent>? _realtimeSub;
  int? _activeStepIndex;

  late QuestionsRepository _questionsRepo;
  late MatchmakingRepository _matchmakingRepo;
  late RealtimeBattleService _realtimeService;
  late BattleHistoryRepository _historyRepo;
  final _random = Random();

  @override
  BattleState build() {
    _questionsRepo = ref.watch(questionsRepositoryProvider);
    _matchmakingRepo = ref.watch(matchmakingRepositoryProvider);
    _realtimeService = ref.watch(realtimeBattleServiceProvider);
    _historyRepo = ref.watch(battleHistoryRepositoryProvider);

    _realtimeSub?.cancel();
    _realtimeSub = _realtimeService.events.listen(_handleRealtimeEvent);
    ref.onDispose(() {
      _cancelAllTimers();
      _realtimeSub?.cancel();
    });

    return initialBattleState();
  }

  void _cancelAllTimers() {
    _questionTimer?.cancel();
    _opponentTimer?.cancel();
    _matchmakingTimeout?.cancel();
    _syncTimeout?.cancel();
  }

  void _handleRealtimeEvent(RealtimeBattleEvent event) {
    switch (event) {
      case OpponentJoinedEvent e:
        if (state.status != BattleStatus.matching) return;
        _matchmakingTimeout?.cancel();
        _startBattleWithOpponent(
          name: e.opponentName,
          elo: e.opponentElo,
          isRealtime: true,
        );
      case OpponentAnsweredEvent e:
        if (state.status != BattleStatus.active) return;
        _registerOpponentAnswerAtIndex(e.questionIndex, e.answerIndex);
    }
  }

  Future<void> startMatchmaking({
    BattleMode mode = BattleMode.ranked,
    String? roomCode,
    String? subject,
    String? courseSlug,
    int? stepIndex,
  }) async {
    _cancelAllTimers();
    _activeStepIndex = stepIndex;

    final player = await _matchmakingRepo.fetchPlayerSnapshot();
    final rankedRoom = mode == BattleMode.ranked
        ? await _matchmakingRepo.createOrJoinRankedRoom(
            subject: subject,
            levelId: player.levelId,
          )
        : null;
    final allocatedRoomId = rankedRoom?.roomId;
    final questions = await resolveBattleQuestions(
      questionsRepo: _questionsRepo,
      rankedRoom: rankedRoom,
      criteria: (subject: subject, levelId: player.levelId, courseSlug: courseSlug),
    );

    state = BattleState(
      status: BattleStatus.matching,
      mode: mode,
      roomCode: roomCode,
      roomId: allocatedRoomId,
      questions: questions,
      currentIndex: 0,
      playerScore: 0,
      opponentScore: 0,
      opponentName: resolveMatchingTitle(
        mode: mode,
        roomCode: roomCode,
        courseSlug: courseSlug,
      ),
      opponentElo: rankedRoom?.opponentElo ?? player.elo,
      playerElo: player.elo,
    );

    if (mode == BattleMode.solo) {
      _matchmakingTimeout = Timer(const Duration(milliseconds: 450), () {
        if (state.status != BattleStatus.matching) return;
        _startBattleWithOpponent(
          name: courseSlug != null ? 'Quiz Chapitre' : 'Entraînement',
          elo: player.elo,
          isRealtime: false,
        );
      });
      return;
    }

    final channelId = mode == BattleMode.friend && roomCode != null
        ? 'room_$roomCode'
        : (allocatedRoomId != null ? 'room_$allocatedRoomId' : 'ranked_lobby');

    await _realtimeService.joinChannel(
      channelId: channelId,
      playerName: player.name,
      playerElo: player.elo,
    );

    if (rankedRoom != null && rankedRoom.hasImmediateOpponent) {
      _startBattleWithOpponent(
        name: rankedRoom.opponentName!,
        elo: rankedRoom.opponentElo ?? EloCalculator.initialElo,
        isRealtime: true,
      );
      return;
    }

    final timeoutDuration = mode == BattleMode.friend
        ? const Duration(seconds: 45)
        : const Duration(seconds: 8);

    _matchmakingTimeout = Timer(timeoutDuration, () {
      if (state.status != BattleStatus.matching) return;
      if (mode == BattleMode.friend) {
        state = state.copyWith(
          opponentName: 'Ton ami ne s\'est pas encore connecté.',
        );
        return;
      }
      _realtimeService.leaveChannel();
      _startWithFallbackBot();
    });
  }

  void _startWithFallbackBot() {
    final bot = pickFallbackBotProfile(
      playerElo: state.playerElo,
      random: _random,
    );
    _startBattleWithOpponent(
      name: bot.name,
      elo: bot.elo,
      isRealtime: false,
    );
  }

  void _startBattleWithOpponent({
    required String name,
    required int elo,
    required bool isRealtime,
  }) {
    state = state.copyWith(
      status: BattleStatus.active,
      opponentName: name,
      opponentElo: elo,
      isRealtime: isRealtime,
      secondsLeft: 15,
    );
    _startQuestionCycle();
  }

  void _startQuestionCycle() {
    _questionTimer?.cancel();
    _opponentTimer?.cancel();

    if (!state.isRealtime && state.mode != BattleMode.solo) {
      final delay = 2 + _random.nextInt(4);
      _opponentTimer =
          Timer(Duration(seconds: delay), _handleSimulatedOpponent);
    }

    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.secondsLeft <= 1) {
        timer.cancel();
        _finalizeQuestionTimeout();
        return;
      }
      state = state.copyWith(secondsLeft: state.secondsLeft - 1);
    });
  }

  void answerQuestion(int optionIndex) {
    if (state.isCurrentAnswered || state.status != BattleStatus.active) return;
    if (state.currentQuestion == null) return;

    _questionTimer?.cancel();
    state = applyPlayerAnswer(state: state, optionIndex: optionIndex);

    final roomId = state.roomId;
    if (roomId != null) {
      _matchmakingRepo.submitBattleAnswer(
        roomId: roomId,
        questionIndex: state.currentIndex,
        selectedIndex: optionIndex,
      );
    }
    if (state.isRealtime) {
      _realtimeService.sendAnswer(
        questionIndex: state.currentIndex,
        answerIndex: optionIndex,
      );
    }
  }

  void _handleSimulatedOpponent() {
    if (state.status != BattleStatus.active) return;
    final question = state.currentQuestion;
    if (question == null) return;

    final botAnswer =
        pickSimulatedBotAnswer(question: question, random: _random);
    _registerOpponentAnswerAtIndex(state.currentIndex, botAnswer);
  }

  void _registerOpponentAnswerAtIndex(int questionIndex, int answerIndex) {
    final nextState = applyOpponentAnswer(
      state: state,
      questionIndex: questionIndex,
      answerIndex: answerIndex,
    );
    if (identical(nextState, state)) return;
    state = nextState;

    if (state.waitingForOpponentSync &&
        state.opponentAnswers.length >= state.questions.length) {
      _syncTimeout?.cancel();
      _finishBattle();
    }
  }

  void _finalizeQuestionTimeout() {
    state = applyQuestionTimeout(state);
    if (!state.isRealtime &&
        state.mode != BattleMode.solo &&
        state.opponentAnswer == null) {
      _opponentTimer?.cancel();
      _handleSimulatedOpponent();
    }
  }

  void advanceNextQuestionImmediately() {
    if (state.waitingForOpponentSync) return;
    _questionTimer?.cancel();
    _opponentTimer?.cancel();
    if (!state.isRealtime &&
        state.mode != BattleMode.solo &&
        state.opponentAnswer == null) {
      _handleSimulatedOpponent();
    }

    final nextIndex = state.currentIndex + 1;
    if (nextIndex >= state.questions.length) {
      if (state.isRealtime &&
          state.opponentAnswers.length < state.questions.length) {
        state = state.copyWith(waitingForOpponentSync: true);
        _syncTimeout = Timer(const Duration(seconds: 6), _finishBattle);
        return;
      }
      _finishBattle();
      return;
    }

    state = state.copyWith(
      currentIndex: nextIndex,
      secondsLeft: 15,
      clearAnswers: true,
    );
    _startQuestionCycle();
  }

  /// Interrompt la session et déclare forfait serveur si un duel classé était actif.
  void abortBattle() {
    final roomId = state.roomId;
    final wasUnfinished = state.status != BattleStatus.finished;
    _cancelAllTimers();
    _realtimeService.leaveChannel();
    if (wasUnfinished && roomId != null) {
      _matchmakingRepo.forfeitBattleMatch(roomId);
    }
  }

  Future<void> _finishBattle() async {
    _cancelAllTimers();
    _realtimeService.leaveChannel();

    final retention = ref.read(retentionNotifierProvider.notifier);
    await retention.recordDuel();
    if (state.outcome == BattleOutcome.victory && _activeStepIndex != null) {
      await retention.advanceStep(_activeStepIndex!);
    }

    final showAd =
        ref.read(monetizationNotifierProvider.notifier).onDuelCompleted();

    state = state.copyWith(
      status: BattleStatus.finished,
      waitingForOpponentSync: false,
      shouldShowInterstitialAd: showAd,
    );

    await persistFinishedOutcome(
      state: state,
      matchmakingRepo: _matchmakingRepo,
      historyRepo: _historyRepo,
    );

    ref.invalidate(currentProfileProvider);
    ref.invalidate(leaderboardProvider);
  }
}

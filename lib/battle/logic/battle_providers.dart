import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../quiz/data/questions_repository.dart';
import '../data/realtime_battle_service.dart';
import 'battle_state.dart';

final battleNotifierProvider =
    NotifierProvider<BattleNotifier, BattleState>(BattleNotifier.new);

class BattleNotifier extends Notifier<BattleState> {
  Timer? _questionTimer;
  Timer? _opponentTimer;
  Timer? _matchmakingTimeout;
  StreamSubscription<RealtimeBattleEvent>? _realtimeSub;

  late final QuestionsRepository _questionsRepo;
  late final RealtimeBattleService _realtimeService;
  final _random = Random();

  SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  static const _botNames = [
    'Awa Touré',
    'Yao Kouamé',
    'Sarah Diallo',
    'Marc N\'Guessan',
    'Fatou Bamba',
  ];

  @override
  BattleState build() {
    _questionsRepo = QuestionsRepository(_client);
    _realtimeService = RealtimeBattleService(_client);

    _realtimeSub = _realtimeService.events.listen(_handleRealtimeEvent);

    ref.onDispose(() {
      _questionTimer?.cancel();
      _opponentTimer?.cancel();
      _matchmakingTimeout?.cancel();
      _realtimeSub?.cancel();
      _realtimeService.dispose();
    });

    return const BattleState(
      status: BattleStatus.matching,
      questions: [],
      currentIndex: 0,
      playerScore: 0,
      opponentScore: 0,
      opponentName: 'Recherche...',
      opponentElo: 1000,
    );
  }

  void _handleRealtimeEvent(RealtimeBattleEvent event) {
    switch (event) {
      case OpponentJoinedEvent e:
        if (state.status == BattleStatus.matching) {
          _matchmakingTimeout?.cancel();
          _startBattleWithOpponent(
            name: e.opponentName,
            elo: e.opponentElo,
            isRealtime: true,
          );
        }
      case OpponentAnsweredEvent e:
        if (state.status == BattleStatus.active && e.questionIndex == state.currentIndex) {
          _registerOpponentAnswer(e.answerIndex);
        }
    }
  }

  Future<void> startMatchmaking({
    BattleMode mode = BattleMode.ranked,
    String? roomCode,
  }) async {
    _questionTimer?.cancel();
    _opponentTimer?.cancel();
    _matchmakingTimeout?.cancel();

    int playerElo = 1000;
    final user = _client?.auth.currentUser;
    if (user != null) {
      try {
        final profile = await _client!
            .from('profiles')
            .select('elo')
            .eq('id', user.id)
            .maybeSingle();
        if (profile != null && profile['elo'] != null) {
          playerElo = (profile['elo'] as num).toInt();
        }
      } catch (_) {
        // Tolérance réseau
      }
    }

    final questions = await _questionsRepo.fetchBattleQuestions(count: 5);

    state = BattleState(
      status: BattleStatus.matching,
      mode: mode,
      roomCode: roomCode,
      questions: questions,
      currentIndex: 0,
      playerScore: 0,
      opponentScore: 0,
      opponentName: _getMatchingTitle(mode, roomCode),
      opponentElo: 1000,
      playerElo: playerElo,
    );

    if (mode == BattleMode.solo) {
      Future.delayed(const Duration(milliseconds: 600), () {
        _startBattleWithOpponent(
          name: 'Entraînement',
          elo: playerElo,
          isRealtime: false,
        );
      });
      return;
    }

    final channelId = mode == BattleMode.friend && roomCode != null
        ? 'room_$roomCode'
        : 'ranked_lobby';

    final connected = await _realtimeService.joinChannel(
      channelId: channelId,
      playerName: _client?.auth.currentUser?.email?.split('@').first ?? 'Joueur',
      playerElo: playerElo,
    );

    if (mode == BattleMode.ranked) {
      _matchmakingTimeout = Timer(const Duration(seconds: 4), () {
        if (state.status == BattleStatus.matching) {
          _startWithFallbackBot();
        }
      });
    } else if (!connected && mode == BattleMode.friend) {
      _startWithFallbackBot();
    }
  }

  String _getMatchingTitle(BattleMode mode, String? roomCode) {
    if (mode == BattleMode.solo) return 'Préparation du quiz...';
    if (mode == BattleMode.friend) return 'Attente de ton ami ($roomCode)...';
    return 'Recherche d\'un adversaire...';
  }

  void _startWithFallbackBot() {
    final opponentName = _botNames[_random.nextInt(_botNames.length)];
    // Écart réaliste autour du niveau de l'élève (-90 à +90)
    final eloGap = _random.nextInt(181) - 90;
    final opponentElo = max(400, state.playerElo + eloGap);

    _startBattleWithOpponent(
      name: opponentName,
      elo: opponentElo,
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
      _opponentTimer = Timer(Duration(seconds: delay), _handleSimulatedOpponent);
    }

    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.secondsLeft <= 1) {
        timer.cancel();
        _finalizeQuestion();
        return;
      }
      state = state.copyWith(secondsLeft: state.secondsLeft - 1);
    });
  }

  void answerQuestion(int optionIndex) {
    if (state.isCurrentAnswered || state.status != BattleStatus.active) return;
    final question = state.currentQuestion;
    if (question == null) return;

    final isCorrect = question.isCorrect(optionIndex);
    final newScore = isCorrect ? state.playerScore + 1 : state.playerScore;

    state = state.copyWith(
      selectedAnswer: optionIndex,
      playerScore: newScore,
    );

    if (state.isRealtime) {
      _realtimeService.sendAnswer(
        questionIndex: state.currentIndex,
        answerIndex: optionIndex,
      );
    }

    if (state.mode == BattleMode.solo || state.opponentAnswer != null) {
      _questionTimer?.cancel();
      Future.delayed(const Duration(milliseconds: 1400), _advanceNextQuestion);
    }
  }

  void _handleSimulatedOpponent() {
    if (state.status != BattleStatus.active) return;
    final question = state.currentQuestion;
    if (question == null) return;

    final answersCorrectly = _random.nextDouble() < 0.65;
    final botAnswer = answersCorrectly ? question.correctIndex : _random.nextInt(4);
    _registerOpponentAnswer(botAnswer);
  }

  void _registerOpponentAnswer(int answerIndex) {
    if (state.opponentAnswer != null) return;
    final question = state.currentQuestion;
    if (question == null) return;

    final isCorrect = question.isCorrect(answerIndex);
    final newScore = isCorrect ? state.opponentScore + 1 : state.opponentScore;

    state = state.copyWith(
      opponentAnswer: answerIndex,
      opponentScore: newScore,
    );

    if (state.isCurrentAnswered) {
      _questionTimer?.cancel();
      Future.delayed(const Duration(milliseconds: 1400), _advanceNextQuestion);
    }
  }

  void _finalizeQuestion() {
    if (!state.isCurrentAnswered) {
      state = state.copyWith(selectedAnswer: -1);
    }
    Future.delayed(const Duration(milliseconds: 1200), _advanceNextQuestion);
  }

  void advanceNextQuestionImmediately() {
    _questionTimer?.cancel();
    _advanceNextQuestion();
  }

  void _advanceNextQuestion() {
    final nextIndex = state.currentIndex + 1;
    if (nextIndex >= state.questions.length) {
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

  Future<void> _finishBattle() async {
    _questionTimer?.cancel();
    _opponentTimer?.cancel();
    _matchmakingTimeout?.cancel();
    _realtimeService.leaveChannel();

    state = state.copyWith(status: BattleStatus.finished);

    final client = _client;
    final user = client?.auth.currentUser;
    if (user == null || state.mode != BattleMode.ranked) return;

    try {
      final currentProfile = await client!
          .from('profiles')
          .select('elo')
          .eq('id', user.id)
          .maybeSingle();

      final currentElo = (currentProfile?['elo'] as num?)?.toInt() ?? 1000;
      final newElo = max(100, currentElo + state.eloDelta);

      await client.from('profiles').update({'elo': newElo}).eq('id', user.id);
    } catch (_) {
      // Tolérance réseau
    }
  }
}

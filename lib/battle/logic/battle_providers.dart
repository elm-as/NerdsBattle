import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../quiz/data/sample_questions.dart';
import 'battle_state.dart';

final battleNotifierProvider = StateNotifierProvider<BattleNotifier, BattleState>(
  (ref) => BattleNotifier(Supabase.instance.client),
);

class BattleNotifier extends StateNotifier<BattleState> {
  BattleNotifier(this._client)
      : super(const BattleState(
          status: BattleStatus.matching,
          questions: [],
          currentIndex: 0,
          playerScore: 0,
          opponentScore: 0,
          opponentName: 'Recherche...',
          opponentElo: 1000,
        ));

  final SupabaseClient _client;
  Timer? _questionTimer;
  Timer? _opponentTimer;
  final _random = Random();

  static const _botNames = [
    'Awa Touré',
    'Yao Kouamé',
    'Sarah Diallo',
    'Marc N\'Guessan',
    'Fatou Bamba',
  ];

  @override
  void dispose() {
    _questionTimer?.cancel();
    _opponentTimer?.cancel();
    super.dispose();
  }

  void startMatchmaking() {
    _questionTimer?.cancel();
    _opponentTimer?.cancel();

    state = const BattleState(
      status: BattleStatus.matching,
      questions: [],
      currentIndex: 0,
      playerScore: 0,
      opponentScore: 0,
      opponentName: 'Recherche d\'un adversaire...',
      opponentElo: 1000,
    );

    // Simulation de matchmaking réactif (1 seconde)
    Future.delayed(const Duration(milliseconds: 1200), _startBattle);
  }

  void _startBattle() {
    final shuffled = List.of(sampleQuizQuestions)..shuffle(_random);
    final questions = shuffled.take(5).toList();
    final opponentName = _botNames[_random.nextInt(_botNames.length)];
    final opponentElo = 950 + _random.nextInt(150);

    state = BattleState(
      status: BattleStatus.active,
      questions: questions,
      currentIndex: 0,
      playerScore: 0,
      opponentScore: 0,
      opponentName: opponentName,
      opponentElo: opponentElo,
      secondsLeft: 15,
    );

    _startQuestionCycle();
  }

  void _startQuestionCycle() {
    _questionTimer?.cancel();
    _opponentTimer?.cancel();

    // Réponse de l'adversaire simulée (entre 2 et 5 secondes)
    final delay = 2 + _random.nextInt(4);
    _opponentTimer = Timer(Duration(seconds: delay), _handleOpponentAnswer);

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

    if (state.opponentAnswer != null) {
      _questionTimer?.cancel();
      Future.delayed(const Duration(milliseconds: 1400), _advanceNextQuestion);
    }
  }

  void _handleOpponentAnswer() {
    if (state.status != BattleStatus.active) return;
    final question = state.currentQuestion;
    if (question == null) return;

    // Précision de l'adversaire de 65%
    final answersCorrectly = _random.nextDouble() < 0.65;
    final botAnswer = answersCorrectly ? question.correctIndex : (_random.nextInt(4));
    final newScore = answersCorrectly ? state.opponentScore + 1 : state.opponentScore;

    state = state.copyWith(
      opponentAnswer: botAnswer,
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

    state = state.copyWith(status: BattleStatus.finished);

    final user = _client.auth.currentUser;
    if (user == null) return;

    // Mise à jour Elo du joueur dans Supabase
    try {
      final currentProfile = await _client
          .from('profiles')
          .select('elo')
          .eq('id', user.id)
          .maybeSingle();

      final currentElo = (currentProfile?['elo'] as num?)?.toInt() ?? 1000;
      final newElo = max(100, currentElo + state.eloDelta);

      await _client
          .from('profiles')
          .update({'elo': newElo})
          .eq('id', user.id);
    } catch (_) {
      // Tolérance réseau
    }
  }
}
